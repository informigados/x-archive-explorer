from __future__ import annotations

import argparse
import sqlite3
from pathlib import Path

from sqlalchemy.engine import make_url

from app.config import Config
from app.extensions import db
from app.models import ApiSyncState


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--has-users", action="store_true")
    args = parser.parse_args()
    url = make_url(Config.SQLALCHEMY_DATABASE_URI)
    if url.get_backend_name() != "sqlite" or not url.database or url.database == ":memory:":
        parser.error("The launcher requires a file-backed SQLite database.")
    path = Path(url.database)
    if not path.is_absolute():
        path = Path(__file__).resolve().parent.parent / "instance" / path
    if not path.exists():
        print("NO_USERS" if args.has_users else "NO_STAMP")
        return

    connection = sqlite3.connect(f"{path.as_uri()}?mode=ro", uri=True)
    try:
        tables = {row[0] for row in connection.execute("SELECT name FROM sqlite_master WHERE type='table'")}
        if args.has_users:
            has_users = "users" in tables and connection.execute("SELECT 1 FROM users LIMIT 1").fetchone()
            print("HAS_USERS" if has_users else "NO_USERS")
            return

        if "alembic_version" in tables and connection.execute("SELECT 1 FROM alembic_version LIMIT 1").fetchone():
            print("NO_STAMP")
            return
        if not tables.intersection(db.metadata.tables):
            print("NO_STAMP")
            return

        missing = set()
        for table in db.metadata.sorted_tables:
            actual = {row[1] for row in connection.execute(f'PRAGMA table_info("{table.name}")')}
            missing.update((table.name, column.name) for column in table.columns if column.name not in actual)
        cursor_columns = {(ApiSyncState.__tablename__, name) for name in ("pending_until_id", "pending_max_id")}
        if "posts_fts" in tables and missing in (set(), cursor_columns):
            print("STAMP_V1" if missing else "STAMP_HEAD")
            return
        parser.error("Unrecognized database schema without migration history. Back up the database before recovery.")
    finally:
        connection.close()


if __name__ == "__main__":
    main()
