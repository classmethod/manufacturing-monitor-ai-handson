"""find_alerts のプロパティベーステスト（受講者が手順 3 で Claude Code に書かせる想定の参考実装）"""

import sqlite3
from datetime import datetime, timedelta
from typing import NamedTuple

from hypothesis import given, settings
from hypothesis import strategies as st

from db.alerts import find_alerts
from db.connection import SCHEMA_PATH

EQUIPMENT_TYPE = "テスト機"
BASE = datetime(2026, 3, 1)


class Case(NamedTuple):
    """Hypothesis が作る入力。失敗したときに、どの値が何かが名前付きで表示される"""

    warning: float  # しきい値も Hypothesis が作る（実際の設備のしきい値は使わない）
    critical: float
    readings: list[tuple[int, float]]  # (BASE からの秒数, 計測値)
    start: int
    rows: int


@st.composite
def cases(draw) -> Case:
    warning = draw(st.integers(1, 9000)) / 100
    critical = draw(st.integers(int(warning * 100), 12000)) / 100
    seconds = draw(st.lists(st.integers(0, 7 * 24 * 3600), max_size=30, unique=True))
    values = [draw(st.integers(0, 15000)) / 100 for _ in seconds]
    start = draw(st.integers(0, len(seconds) + 2))
    rows = draw(st.integers(0, len(seconds) + 2))
    return Case(warning, critical, list(zip(seconds, values, strict=True)), start, rows)


def build_db(readings) -> sqlite3.Connection:
    conn = sqlite3.connect(":memory:")
    conn.executescript(SCHEMA_PATH.read_text(encoding="utf-8"))
    conn.execute(
        "INSERT INTO equipment (equipment_id, name, type, location, installed_on)"
        " VALUES (1, 'テスト設備', ?, 'A棟', '2026-01-01')",
        (EQUIPMENT_TYPE,),
    )
    conn.executemany(
        "INSERT INTO sensor_readings (equipment_id, timestamp, temperature, vibration, power_kw)"
        " VALUES (1, ?, ?, 0, 0)",
        [((BASE + timedelta(seconds=s)).isoformat(), v) for s, v in readings],
    )
    return conn


@settings(max_examples=300, deadline=None)
@given(cases())
def test_find_alerts_properties(case: Case):
    warning, critical, readings, start, rows = case
    thresholds = {EQUIPMENT_TYPE: {"temperature": {"warning": warning, "critical": critical}}}
    resp = find_alerts(build_db(readings), 1, "temperature", start=start, rows=rows, thresholds=thresholds)
    alerts, num_found = resp["alerts"], resp["num_found"]

    # 1. alerts に含まれる値は、すべて warning 以上
    assert all(a["value"] >= warning for a in alerts)
    # 2. level は、critical 以上なら "critical"、それ以外は "warning"
    assert all(a["level"] == ("critical" if a["value"] >= critical else "warning") for a in alerts)
    # 3. alerts は時刻の昇順
    timestamps = [a["timestamp"] for a in alerts]
    assert timestamps == sorted(timestamps)
    # 4. alerts の件数は min(rows, max(0, num_found - start))
    assert len(alerts) == min(rows, max(0, num_found - start))
    # 5. num_found は、入れた計測値のうち warning 以上の件数と等しい
    assert num_found == sum(1 for _, v in readings if v >= warning)
