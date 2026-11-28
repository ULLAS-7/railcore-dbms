# RailCore 3.0 — Resume Bullets & Interview Preparation (`RESUME_BULLETS.md`)

## ATS-Friendly Resume Bullets
- Architected **RailCore**, a full-stack railway reservation DBMS featuring a 13-table normalized schema (SQLite/PostgreSQL), partial unique indexes for multi-stop segment seat reuse, and `AFTER UPDATE` triggers for atomic RAC/waitlist promotion.
- Built a FastAPI + SQLite/WASM interactive **SQL Studio** supporting role-based access control (Public Read-Only, Teacher/Admin, Isolated DDL Sandbox), `BEGIN`/`COMMIT`/`ROLLBACK` transaction controls, and real multi-connection concurrency conflict testing.
- Verified core booking invariants—including idempotent reservations, simultaneous overlapping berth lock rejection, and demographic Lower Berth prioritization—via an automated `pytest` integration suite (8/8 passing).

## 30-Second Interview Introduction
"RailCore is an academic railway reservation and management system I built to solve two classic database problems: intermediate seat wastage on multi-stop routes and double-booking race conditions. Instead of locking a seat for the whole trip, I decomposed routes into sequential legs enforced by a partial unique index at the database level, paired with SQL triggers that automatically promote RAC and waitlisted passengers on cancellation, plus a live 3-panel SQL Studio for real query execution."

## 2-Minute Technical Explanation
1. **Schema & Segment Locking:** Recurring `trains` and `train_route_stops` are separated from dated `train_runs`. Bookings store `from_stop_seq` and `to_stop_seq`, and `seat_allocations` inserts one row per route leg `[from_seq, to_seq - 1]`. A partial unique index `uq_active_seat_leg(run_id, berth_id, leg_seq) WHERE status = 'BOOKED'` guarantees at the storage engine level that overlapping bookings fail atomically while non-overlapping legs share the same seat.
2. **Waitlist Trigger Cascade:** Updating `booking_passengers.current_status = 'CAN'` fires `trg_auto_promote_on_cancellation`, which releases the passenger's legs, computes a 90% simulated refund in `payments`, checks segment compatibility for the next RAC passenger, promotes `RAC -> CNF`, advances `WL -> RAC`, and logs every step in `promotion_audit_logs`.
3. **Dual-Engine Architecture & Security:** Locally, FastAPI + Python `sqlite3` runs true multi-thread concurrency tests; on Vercel static hosting, `sql.js` (SQLite WASM) + IndexedDB runs the exact same SQL schema and triggers in-browser with Public Read-Only, Teacher/Admin, and Isolated Sandbox isolation.

## Key Engineering Trade-offs
- **Route-Leg Rows vs. PostgreSQL `int4range` Exclusion Constraints:** Chose discrete route-leg rows + partial unique index so the exact same SQL constraint works identically in both PostgreSQL and SQLite/WASM.
- **Integer Paise vs. Floating-Point:** Stored all monetary values in integer paise in SQLite to avoid IEEE-754 rounding drift, with `NUMERIC(10,2)` provided in the PostgreSQL migration.
