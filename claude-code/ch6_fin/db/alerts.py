"""アラート検索: しきい値（warning）以上のセンサー計測値を時刻順にページングして返す"""

import sqlite3

from db.connection import THRESHOLDS

PARAMS = ("temperature", "vibration", "rpm", "power_kw", "pressure")


def find_alerts(
    conn: sqlite3.Connection,
    equipment_id: int,
    param: str,
    *,
    start: int = 0,
    rows: int = 20,
    thresholds: dict = THRESHOLDS,
) -> dict:
    """指定設備・パラメータの計測値のうち warning 以上のものを返す。

    - alerts: timestamp 昇順で start 件目から rows 件。各要素は timestamp / value / level
    - num_found: warning 以上の計測値の総数（ページングに関係なく数える）
    - level: critical 以上なら "critical"、それ以外は "warning"
    """
    if param not in PARAMS:
        raise ValueError(f"unknown param: {param}")

    (equipment_type,) = conn.execute("SELECT type FROM equipment WHERE equipment_id = ?", (equipment_id,)).fetchone()
    threshold = thresholds[equipment_type][param]
    warning, critical = threshold["warning"], threshold["critical"]

    where = f"equipment_id = ? AND {param} IS NOT NULL AND {param} >= ?"
    (num_found,) = conn.execute(
        f"SELECT COUNT(*) FROM sensor_readings WHERE {where}", (equipment_id, warning)
    ).fetchone()
    cur = conn.execute(
        f"SELECT timestamp, {param} FROM sensor_readings WHERE {where} ORDER BY timestamp LIMIT ? OFFSET ?",
        (equipment_id, warning, rows, start),
    )
    alerts = [
        {"timestamp": ts, "value": value, "level": "critical" if value >= critical else "warning"} for ts, value in cur
    ]
    return {"alerts": alerts, "num_found": num_found}
