# RailCore Repository Audit (`PROJECT_AUDIT.md`)

**Audit Date:** 2026-11-29  
**Audited Branch:** `main` (preserved untouched at commit `336c417`)  
**Development Branch:** `railcore-3.0`

---

## 1. Executive Summary
The existing repository (`RailCore`) contained a strong conceptual PostgreSQL DDL/PLpgSQL draft (`railcore_complete_schema.sql`, `schema_part1..7.sql`), a Mermaid ER diagram (`ER_Diagram.md`), a static HTML dashboard (`index.html`), a print report (`PROJECT_REPORT.html`), and presentation slides (`PRESENTATION_SLIDES.html`). However, the web application was **completely disconnected from any real relational database**, relying on hardcoded JavaScript arrays and a simulated SQL console.

---

## 2. Critical Defects & Gaps Identified

### A. Fake SQL Execution & In-Memory Simulation (`index.html`)
- **Hardcoded State:** `INITIAL_DB` in `index.html` stored synthetic arrays in JavaScript memory. Refreshing the browser discarded all bookings, cancellations, and audit logs.
- **Broken SQL Console:** `runConsoleSQL()` used naive `query.toUpperCase().includes('TABLE_NAME')` string matching rather than a SQL parser/engine. Running `SELECT * FROM berth_segment_locks WHERE lock_status = 'NOT BOOKED';` erroneously returned all 4 `BOOKED` rows.
- **No Real Trigger/Procedure Execution:** Clicking "Book" or "Cancel" ran hardcoded JS DOM updates rather than executing SQL transactions, triggers, or constraints.

### B. Schema, Normalization & Data Integrity Issues
1. **Missing `train_runs` Entity:** `pnr_bookings` and `berth_segment_locks` coupled recurring train definitions directly to `journey_date`, preventing clean per-run status (`SCHEDULED`, `CHART_PREPARED`, `CANCELLED`) and quota/RAC limits.
2. **Duplicate Coach Designators (`schema_part6_seed_data_1.sql`):** Train `22691` defined `A1` and `A2` for `1A` and again `A1` and `A2` for `3A` because `train_coaches` lacked `UNIQUE (train_number, coach_designator)` and `UNIQUE (train_number, coach_position)`.
3. **Missing Unique Constraint on `berths_inventory`:** `berths_inventory` lacked `UNIQUE (coach_id, berth_number)`.
4. **Imprecise Monetary Types in `init_db.py`:** Used SQLite `REAL` (floating-point) instead of integer paise (`INTEGER`) or exact `NUMERIC(10,2)`.
5. **Inconsistent Route Data:** `schema_part6_seed_data_1.sql` defined Train `20607` as `MAS -> SBC -> YPR -> MYS` (485 km), whereas `index.html` used `MAS -> KPD -> SBC -> MYS` (496 km).
6. **Temporal `CHECK` Constraint Trap:** `pnr_bookings` enforced `CHECK (journey_date >= CURRENT_DATE)`, which breaks historical seed data and database restores on subsequent days.

### C. Security, Auth & UX Gaps
- **No Authentication / RBAC:** No login, OAuth flow, or role separation between Public Read-Only visitors, Passengers, and Teacher/Admin evaluators.
- **No Automated Tests:** Zero `pytest` or concurrency tests verifying overlapping bookings, duplicate payments, repeated cancellations, or rollback behavior.
- **Diagram & Presentation Format:** ER and Schema diagrams existed only as Mermaid markdown text (not deterministic Chen-notation / Crow's Foot `.svg`/`.png`), and slides were HTML-only (no editable `.pptx`).

---

## 3. Remediation Plan (RailCore 3.0)
1. **Unified 13-Table Relational Schema** (`database/schema.sql`, `database/triggers.sql`, `database/views.sql`, `database/seed.sql`) with `train_runs`, `seat_allocations` (route-leg uniqueness preventing double-booking at the DB level), integer paise monetary columns, and genuine `AFTER UPDATE` waitlist promotion triggers.
2. **FastAPI Backend (`backend/app.py`) + Real SQLite WASM (`sql.js`) Engine**: Real SQL execution both locally (persisted to `railcore.db` via Python `sqlite3` with true multi-connection concurrency testing) and on Vercel (via `sql.js` + IndexedDB persistence).
3. **Authentication & RBAC**: Passenger & Teacher/Admin login + Google OAuth-style demo flow + Public Read-Only / Teacher Demo / Isolated DDL Sandbox modes in SQL Studio.
4. **Academic Deliverables**: Deterministic Chen ER & Relational Schema `.svg`/`.png` diagrams, 30+ verified SQL queries, 40+ viva Q&As, editable `presentation/RailCore_DBMS.pptx`, and automated `pytest` suite.
