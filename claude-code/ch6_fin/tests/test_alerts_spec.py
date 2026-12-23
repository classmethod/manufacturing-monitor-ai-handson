"""find_alerts を、Lean で仕様との一致を証明済みの判定器 alert-check で検査するプロパティベーステスト

1. Hypothesis でしきい値・計測値・ページング指定を生成する
2. 一時 DB に計測値（検査対象の設備と、別の設備の分）を入れて find_alerts（実装）を呼ぶ
3. 検査対象の設備の計測値を、DB を通さずに仕様の Env に変換する
4. 入力と応答を JSON にして alert-check に渡し、仕様を満たすかを判定させる
"""

import json
import sqlite3
import subprocess
from datetime import datetime, timedelta
from pathlib import Path

import pytest
from hypothesis import example, given, settings
from hypothesis import strategies as st

from db.alerts import find_alerts
from db.connection import SCHEMA_PATH

LEAN_DIR = Path(__file__).resolve().parent.parent / "lean"
CHECKER = LEAN_DIR / ".lake" / "build" / "bin" / "alert-check"
BASE = datetime(2026, 3, 1)
EQUIPMENT_TYPE = "テスト機"
PARAM = "temperature"
TARGET_ID = 1
OTHER_ID = 2


@pytest.fixture(scope="module", autouse=True)
def checker_is_built():
    """判定器が未ビルド、または Lean のソースより古い場合は、スキップせずに失敗させる"""
    if not CHECKER.exists():
        pytest.fail("判定器 alert-check がありません。lean/ で lake build を実行してください")
    newest_source = max(p.stat().st_mtime for p in LEAN_DIR.glob("*.lean"))
    if CHECKER.stat().st_mtime < newest_source:
        pytest.fail("判定器 alert-check が Lean のソースより古いです。lean/ で lake build を実行してください")


def to_ts(second: int) -> str:
    return (BASE + timedelta(seconds=second)).isoformat()


def ts_key(ts: str) -> int:
    """時刻を BASE からの秒数にする（Lean 側は整数で扱う）"""
    return int((datetime.fromisoformat(ts) - BASE).total_seconds())


def scaled(value: float) -> int:
    """センサー値を 100 倍した整数にする（Lean 側は自然数で扱う）"""
    return round(value * 100)


@st.composite
def cases(draw):
    warning = draw(st.integers(1, 9000))
    critical = draw(st.integers(warning, 12000))
    # 境界の前後（warning - 1, warning, critical - 1, critical, critical + 1）が出やすいように混ぜる
    near_boundary = st.sampled_from([warning - 1, warning, critical - 1, critical, critical + 1])
    value = st.one_of(st.integers(0, 15000), near_boundary)
    n = draw(st.integers(0, 30))
    values = draw(st.lists(value, min_size=n, max_size=n))
    # 秒単位でばらばらの時刻（重複なし）を作る
    seconds = sorted(draw(st.lists(st.integers(0, 7 * 24 * 3600), min_size=n, max_size=n, unique=True)))
    insert_order = draw(st.permutations(range(n)))
    other_values = draw(st.lists(st.integers(0, 15000), max_size=10))
    start = draw(st.integers(0, n + 2))
    rows = draw(st.integers(0, n + 2))
    return warning, critical, values, seconds, insert_order, other_values, start, rows


def build_db(values, seconds, insert_order, other_values) -> sqlite3.Connection:
    conn = sqlite3.connect(":memory:")
    conn.executescript(SCHEMA_PATH.read_text(encoding="utf-8"))
    for eid in (TARGET_ID, OTHER_ID):
        conn.execute(
            "INSERT INTO equipment (equipment_id, name, type, location, installed_on) VALUES (?, ?, ?, ?, ?)",
            (eid, f"テスト設備{eid}", EQUIPMENT_TYPE, "A棟", "2026-01-01"),
        )
    insert = (
        "INSERT INTO sensor_readings (equipment_id, timestamp, temperature, vibration, power_kw) VALUES (?, ?, ?, 0, 0)"
    )
    # 挿入順をばらばらにして、実装の ORDER BY が効いているかも確かめる
    for i in insert_order:
        conn.execute(insert, (TARGET_ID, to_ts(seconds[i]), values[i] / 100))
    # 別の設備の計測値（検査対象の結果に混ざってはいけない）
    for j, v in enumerate(other_values):
        conn.execute(insert, (OTHER_ID, to_ts(j), v / 100))
    return conn


def run_checker(payload: dict) -> dict:
    proc = subprocess.run([CHECKER], input=json.dumps(payload) + "\n", capture_output=True, text=True, check=False)
    lines = proc.stdout.splitlines()
    assert lines, f"判定器が何も出力しませんでした（exit={proc.returncode}）: {proc.stderr}"
    result = json.loads(lines[0])
    assert "error" not in result, f"判定器が入力を読めませんでした: {result['error']}"
    return result


@settings(max_examples=300, deadline=None)
@given(cases())
# 境界値とページングの端を固定で試す例
@example((5000, 6000, [4999, 5000, 5999, 6000, 6001], [0, 1, 2, 3, 4], [4, 2, 0, 3, 1], [7000], 0, 10))
@example((5000, 5000, [4999, 5000, 5001], [0, 1, 2], [0, 1, 2], [], 0, 10))
@example((5000, 6000, [5000, 6000, 7000], [0, 1, 2], [0, 1, 2], [], 0, 0))
@example((5000, 6000, [5000, 6000, 7000], [0, 1, 2], [0, 1, 2], [], 3, 10))
@example((5000, 6000, [5000, 6000, 7000], [0, 1, 2], [0, 1, 2], [], 2, 10))
def test_find_alerts_satisfies_spec(case):
    warning, critical, values, seconds, insert_order, other_values, start, rows = case
    thresholds = {EQUIPMENT_TYPE: {PARAM: {"warning": warning / 100, "critical": critical / 100}}}

    conn = build_db(values, seconds, insert_order, other_values)
    resp = find_alerts(conn, TARGET_ID, PARAM, start=start, rows=rows, thresholds=thresholds)

    payload = {
        "threshold": {"warning": warning, "critical": critical},
        # 仕様側の Env は DB を通さずに元データから作る（検査対象の設備だけ、時刻の昇順）
        "readings": [{"ts": s, "value": v} for s, v in zip(seconds, values, strict=True)],
        "request": {"start": start, "rows": rows},
        "response": {
            "alerts": [
                {"ts": ts_key(a["timestamp"]), "value": scaled(a["value"]), "level": a["level"]} for a in resp["alerts"]
            ],
            "num_found": resp["num_found"],
        },
    }
    result = run_checker(payload)
    assert result["ok"], f"failed={result.get('failed')} expected={result.get('expected')} actual={payload['response']}"
