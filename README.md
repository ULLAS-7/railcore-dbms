# RailCore 3.0 — Intelligent Railway Reservation & Management System

> **Independent Academic DBMS Prototype** (inspired by Indian Railways reservation mechanics; not an official IRCTC product).

**Live Deployment:** [https://railcore-dbms.vercel.app](https://railcore-dbms.vercel.app)

---

## Core Engineering Innovations

1. **Segment-Based Seat Allocation (`seat_allocations`):**  
   On a multi-stop route (`MYS → SBC → KPD → MAS`), Passenger A can reserve Seat 12 for `MYS → SBC` (Leg 1) and Passenger B can reserve the **exact same Seat 12** for `SBC → MAS` (Legs 2 & 3). Enforced at the storage engine level via partial unique index `uq_active_seat_leg(run_id, berth_id, leg_seq) WHERE status = 'BOOKED'`.
2. **Trigger-Driven Waitlist Promotion (`trg_auto_promote_on_cancellation`):**  
   Cancelling a confirmed passenger fires `AFTER UPDATE` triggers that release route legs, compute a 90% simulated refund, verify segment compatibility for the next RAC passenger, promote `RAC → CNF`, advance `WL → RAC`, and log an immutable audit entry.
3. **Interactive 3-Panel SQL Studio:**  
   Genuine SQLite engine execution (FastAPI + SQLite3 locally; `sql.js` WASM + IndexedDB on Vercel) with Public Read-Only, authenticated Teacher/Admin (`teacher@railcore.in`), and isolated Academic Sandbox modes.
4. **Live Multi-Connection Concurrency Experiment:**  
   Spawns two independent OS threads/database connections attempting overlapping berth reservations simultaneously to demonstrate conflict rollback and zero double-booking.

## Technology Stack
- **Database:** SQLite 3 (local & WASM) + PostgreSQL 14+ migration (`database/migrations/001_postgres_schema.sql`)
- **Backend:** Python 3.11, FastAPI, Uvicorn, PBKDF2-SHA256 / HMAC Auth
- **Frontend:** HTML5, Tailwind CSS, Vanilla ES6 JavaScript, `sql.js`
- **Testing & Tooling:** `pytest` (8/8 passing), `python-pptx`, deterministic SVG/PNG diagram generator

## Quick Local Setup
```bash
git clone https://github.com/ULLAS-7/railcore-dbms.git
cd railcore-dbms
git checkout railcore-3.0
pip install -r requirements.txt
python init_db.py
python server.py
# Open http://localhost:8080
```

## Demo Credentials
- **Passenger:** `passenger@railcore.in` / `RailCore@123` (or Google OAuth Demo button)
- **Teacher / Admin:** `teacher@railcore.in` / `AdminDBMS@2026`

## Repository Structure
- `database/` — `schema.sql`, `indexes.sql`, `views.sql`, `triggers.sql`, `seed.sql`, `demo_queries.sql`, `migrations/`
- `backend/` — FastAPI server (`app.py`)
- `diagrams/` — `ER_Diagram.svg/png`, `Relational_Schema.svg/png`, `Architecture.svg`
- `presentation/` — `RailCore_DBMS.pptx`, `RailCore_DBMS.pdf`, `Speaker_Notes.md`
- `docs/` — `PROJECT_AUDIT.md`, `NORMALIZATION.md`, `VIVA_GUIDE.md`, `TEST_RESULTS.md`, `RESUME_BULLETS.md`
- `tests/` — `test_railcore_suite.py`

## Verification
```bash
python -m pytest tests/test_railcore_suite.py -v
# 8 passed in 4.68s
```
