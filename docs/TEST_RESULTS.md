# RailCore 3.0 — Automated Test Results (`TEST_RESULTS.md`)

**Test Suite:** `tests/test_railcore_suite.py`  
**Command:** `python -m pytest tests/test_railcore_suite.py -v`  
**Measured Result:** **8 passed in 4.68s** (0 failed, 0 skipped)

| Test Name | Scope Verified | Outcome |
| :--- | :--- | :--- |
| `test_non_overlapping_segment_reuse_and_persistence` | Two bookings on MYS→SBC and SBC→MAS reuse same EC berth & persist | **PASSED** |
| `test_simultaneous_overlapping_concurrency_conflict` | Two OS threads/connections book overlapping legs; 1 commits, 1 rolls back on `uq_active_seat_leg` | **PASSED** |
| `test_idempotency_prevents_duplicate_booking` | Re-submitting same `idempotency_key` returns existing PNR without duplicate rows | **PASSED** |
| `test_invalid_route_and_invalid_date` | Reverse stop sequence and malformed `journey_date` return HTTP `400` | **PASSED** |
| `test_multi_passenger_and_senior_lb_priority` | Multi-passenger booking assigns `LB` to age 68 passenger | **PASSED** |
| `test_waitlist_promotion_trigger_and_repeated_cancel` | Cancel fires triggers (`RAC->CNF`, `WL->RAC`, audit log); 2nd cancel returns `409` | **PASSED** |
| `test_sql_studio_security_rollback_and_sandbox_isolation` | Public `INSERT` blocked (`403`), `ROLLBACK` discards `DELETE`, Sandbox DDL isolated | **PASSED** |
| `test_public_pnr_redacts_sensitive_fields` | Unauthenticated PNR lookup masks name (`R***`) and omits `age` | **PASSED** |
