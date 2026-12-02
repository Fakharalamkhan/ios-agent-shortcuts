"""SQLite (WAL mode) persistence for user-created shortcuts."""

import json
import sqlite3
from datetime import datetime, timezone
from pathlib import Path

from models import ActionPlan, ShortcutRecord, TriggerType


class ShortcutStore:
    """Thread-safe SQLite store for saved automation shortcuts."""

    def __init__(self, db_path: Path | str):
        self.db_path = Path(db_path)
        self.db_path.parent.mkdir(parents=True, exist_ok=True)
        self._init_db()

    def _connect(self) -> sqlite3.Connection:
        conn = sqlite3.connect(self.db_path)
        conn.row_factory = sqlite3.Row
        conn.execute("PRAGMA journal_mode=WAL;")
        return conn

    def _init_db(self) -> None:
        with self._connect() as conn:
            conn.execute(
                """
                CREATE TABLE IF NOT EXISTS shortcuts (
                    id INTEGER PRIMARY KEY AUTOINCREMENT,
                    name TEXT NOT NULL,
                    trigger_type TEXT NOT NULL,
                    trigger_value TEXT NOT NULL,
                    plan_json TEXT NOT NULL,
                    created_at TEXT NOT NULL
                )
                """
            )

    def create(self, name: str, plan: ActionPlan) -> ShortcutRecord:
        now = datetime.now(timezone.utc).isoformat()
        with self._connect() as conn:
            cur = conn.execute(
                """
                INSERT INTO shortcuts (name, trigger_type, trigger_value, plan_json, created_at)
                VALUES (?, ?, ?, ?, ?)
                """,
                (
                    name,
                    plan.trigger.type.value,
                    plan.trigger.value,
                    plan.model_dump_json(),
                    now,
                ),
            )
            row_id = cur.lastrowid
        return ShortcutRecord(
            id=row_id,
            name=name,
            trigger_type=plan.trigger.type,
            trigger_value=plan.trigger.value,
            plan=plan,
            created_at=now,
        )

    def list_all(self) -> list[ShortcutRecord]:
        with self._connect() as conn:
            rows = conn.execute("SELECT * FROM shortcuts ORDER BY id DESC").fetchall()
        return [self._row_to_record(r) for r in rows]

    def get(self, shortcut_id: int) -> ShortcutRecord | None:
        with self._connect() as conn:
            row = conn.execute("SELECT * FROM shortcuts WHERE id = ?", (shortcut_id,)).fetchone()
        return self._row_to_record(row) if row else None

    def delete(self, shortcut_id: int) -> bool:
        with self._connect() as conn:
            cur = conn.execute("DELETE FROM shortcuts WHERE id = ?", (shortcut_id,))
        return cur.rowcount > 0

    @staticmethod
    def _row_to_record(row: sqlite3.Row) -> ShortcutRecord:
        plan = ActionPlan.model_validate(json.loads(row["plan_json"]))
        return ShortcutRecord(
            id=row["id"],
            name=row["name"],
            trigger_type=TriggerType(row["trigger_type"]),
            trigger_value=row["trigger_value"],
            plan=plan,
            created_at=row["created_at"],
        )
