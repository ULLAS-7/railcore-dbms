"""
RailCore 3.0 Database Initializer
Builds railcore.db from the authoritative SQL files in database/.
"""
import os
import sqlite3

BASE_DIR = os.path.dirname(os.path.abspath(__file__))
DB_FILE = os.path.join(BASE_DIR, "railcore.db")
SQL_FILES = [
    os.path.join(BASE_DIR, "database", "schema.sql"),
    os.path.join(BASE_DIR, "database", "indexes.sql"),
    os.path.join(BASE_DIR, "database", "views.sql"),
    os.path.join(BASE_DIR, "database", "triggers.sql"),
    os.path.join(BASE_DIR, "database", "seed.sql"),
]


def init_database(db_path: str = DB_FILE) -> sqlite3.Connection:
    if os.path.exists(db_path):
        os.remove(db_path)

    conn = sqlite3.connect(db_path)
    conn.execute("PRAGMA foreign_keys = ON;")
    for sql_file in SQL_FILES:
        with open(sql_file, "r", encoding="utf-8") as fp:
            conn.executescript(fp.read())
    conn.commit()
    return conn


if __name__ == "__main__":
    conn = init_database()
    tables = [
        r[0]
        for r in conn.execute(
            "SELECT name FROM sqlite_master WHERE type='table' AND name NOT LIKE 'sqlite_%' ORDER BY name"
        ).fetchall()
    ]
    views = [
        r[0]
        for r in conn.execute(
            "SELECT name FROM sqlite_master WHERE type='view' ORDER BY name"
        ).fetchall()
    ]
    triggers = [
        r[0]
        for r in conn.execute(
            "SELECT name FROM sqlite_master WHERE type='trigger' ORDER BY name"
        ).fetchall()
    ]
    print(f"Initialized {DB_FILE}")
    print(f"Tables ({len(tables)}): {', '.join(tables)}")
    print(f"Views ({len(views)}): {', '.join(views)}")
    print(f"Triggers ({len(triggers)}): {', '.join(triggers)}")
    conn.close()
