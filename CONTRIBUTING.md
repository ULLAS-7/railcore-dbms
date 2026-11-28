# Contributing to RailCore

1. Fork the repository and branch from `railcore-3.0`.
2. Install dependencies: `pip install -r requirements.txt`.
3. Re-initialize the local SQLite database after schema edits: `python init_db.py`.
4. Run the full test suite before opening a PR: `python -m pytest tests/test_railcore_suite.py -v`.
5. Keep monetary columns in integer paise (SQLite) or `NUMERIC(10,2)` (PostgreSQL) — never `FLOAT`.
