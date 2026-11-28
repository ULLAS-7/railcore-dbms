# RailCore 3.0 — 42 Viva Voce Questions & Answers (`VIVA_GUIDE.md`)

1. **What is RailCore?** An academic Railway Reservation & Management DBMS implementing segment-based seat allocation, ACID concurrency, and trigger-driven waitlist promotion.
2. **How many tables are in RailCore 3.0?** 13 normalized tables (`users`, `stations`, `trains`, `train_route_stops`, `train_runs`, `coaches`, `berths`, `fare_rules`, `bookings`, `booking_passengers`, `seat_allocations`, `payments`, `promotion_audit_logs`).
3. **Why separate `trains` from `train_runs`?** `trains` defines the recurring route/schedule, while `train_runs` represents a specific dated departure with its own `run_status` (`SCHEDULED`, `CHART_PREPARED`, `CANCELLED`).
4. **How does segment-based seat allocation work?** A 4-stop route has 3 legs (1, 2, 3). `seat_allocations` locks only legs `[from_stop_seq, to_stop_seq - 1]`, letting non-overlapping passengers share the same berth.
5. **How is double-booking prevented at the DB level?** Partial unique index `uq_active_seat_leg(run_id, berth_id, leg_seq) WHERE status = 'BOOKED'`.
6. **What happens if two connections book overlapping legs simultaneously?** One commits; the second hits a `UNIQUE constraint failed` error inside its transaction and rolls back cleanly.
7. **What is the difference between `ER_Diagram` and `Relational_Schema`?** ER uses Chen notation (entities, diamonds, ovals) conceptually; Relational Schema shows physical table boxes, data types, PKs, and directed FK arrows.
8. **Why use integer paise (`fare_paise`) instead of `FLOAT`?** Floating-point arithmetic introduces rounding errors (e.g., `0.1 + 0.2 != 0.3`). Integer paise (or `NUMERIC(10,2)` in PostgreSQL) is exact.
9. **What is 1NF?** Atomic column values with no repeating groups (passenger rows split from `bookings`).
10. **What is 2NF?** No partial dependencies on composite keys (`station_name` moved out of `train_route_stops` into `stations`).
11. **What is 3NF?** No transitive dependencies (`base_rate` moved to `fare_rules`, not stored per booking).
12. **What is BCNF?** Every non-trivial functional dependency $X \to Y$ has a superkey $X$ on the left-hand side.
13. **What is a candidate key?** A minimal superkey (e.g., `(train_number, coach_designator)` in `coaches`).
14. **What is a composite key?** A key spanning multiple columns, e.g., `(train_number, stop_sequence_number)` in `train_route_stops`.
15. **What is `ON DELETE CASCADE` used for?** Deleting a `bookings` row automatically deletes its child `booking_passengers` and `seat_allocations`.
16. **What is `ON DELETE RESTRICT` used for?** Prevents deleting a `station` or `train` if active `bookings` or `train_route_stops` still reference it.
17. **What does `trg_auto_promote_on_cancellation` do?** Fires `AFTER UPDATE OF current_status ON booking_passengers` when set to `'CAN'`, releases legs, credits a 90% simulated refund, and promotes an eligible RAC passenger.
18. **How is infinite trigger recursion avoided?** Triggers fire only on specific transitions (`OLD.current_status != 'CAN' AND NEW.current_status = 'CAN'`, and `OLD.current_status = 'RAC' AND NEW.current_status = 'CNF'`).
19. **Why verify segment compatibility before promoting RAC?** An RAC passenger travelling MYS→MAS cannot take a berth freed only for MYS→SBC if SBC→MAS is still occupied.
20. **How is RAC represented?** As `booking_passengers` with `current_status = 'RAC'` and a queue number (`rac_or_wl_number`), without locking full berth legs until promoted to `CNF`.
21. **What is `idempotency_key` in `bookings`?** A unique token preventing duplicate bookings if the user double-clicks or retries a network request.
22. **What happens on repeated cancellation?** Returns HTTP `409 Conflict` so duplicate refunds or promotions never occur.
23. **How does `sp_prepare_reservation_chart` / chart prep work?** Marks `train_runs.run_status = 'CHART_PREPARED'`, blocks new bookings via `trg_block_booking_on_closed_run`, and issues 100% refunds to remaining `WL` passengers.
24. **What are the 4 views in RailCore?** `vw_pnr_complete_status`, `vw_station_display_board`, `vw_railway_revenue_analytics`, `vw_segment_utilization`.
25. **Why use Views?** Abstraction, security (hiding internal columns), and reusable analytical joins.
26. **What is the difference between DDL, DML, DQL, DCL, TCL?** Schema (`CREATE`), Data (`INSERT/UPDATE/DELETE`), Query (`SELECT`), Control (`GRANT`/roles), Transaction (`BEGIN/COMMIT/ROLLBACK`).
27. **How is DCL demonstrated?** Through three isolated security modes: Public Read-Only, authenticated Teacher/Admin, and isolated Academic Sandbox.
28. **What does `ROLLBACK` do?** Discards all uncommitted `INSERT`/`UPDATE`/`DELETE` changes in the current transaction.
29. **What is `SAVEPOINT`?** A named checkpoint inside a transaction allowing partial rollback.
30. **What are ACID properties?** Atomicity, Consistency, Isolation, Durability.
31. **What does `EXPLAIN QUERY PLAN` show?** Whether SQLite uses a full table scan (`SCAN`) or B-Tree index lookup (`SEARCH ... USING INDEX`).
32. **What is Relational Division?** Finding entities related to *all* items in a target set (e.g., trains stopping at all stations in `{'SBC', 'MAS'}`), written in SQL via `NOT EXISTS (... EXCEPT ...)`.
33. **What is a Correlated Subquery?** An inner query referencing a column from the outer query (e.g., checking `NOT EXISTS` in `seat_allocations` for each `berths` row).
34. **What is a CTE?** Common Table Expression (`WITH ... AS (...)`) for readable modular queries.
35. **How does public PNR enquiry protect privacy?** Unauthenticated queries redact passenger names (`R***`) and hide ages.
36. **How is demographic priority handled?** Passengers aged $\ge 60$ or females $\ge 45$ are ordered first toward available `LB` (Lower Berth) seats.
37. **How does dynamic flexi-fare work?** Increases base fare by 10% steps above 50% occupancy, capped at 1.5x, then applies Tatkal/senior concession/GST.
38. **Why is `sql.js` (WASM) used alongside FastAPI?** FastAPI + SQLite3 runs locally for true multi-thread concurrency, while `sql.js` + IndexedDB ensures real SQL execution persists on Vercel static hosting.
39. **How is password security handled?** PBKDF2-SHA256 hashing and HMAC-SHA256 signed session tokens.
40. **What are the 3 SQL Studio protections?** Read-only role enforcement, session-bound transactions with row caps (500 rows), and an isolated `sandbox.db` for destructive DDL.
41. **What does `trg_block_booking_on_closed_run` do?** A `BEFORE INSERT` trigger raising `ABORT` if a booking targets a `CANCELLED` or `CHART_PREPARED` run.
42. **Can RailCore scale to other industries?** Yes—any multi-stop network (private buses, shuttles, ferries) can reuse the `train_runs` + `seat_allocations` leg model.
