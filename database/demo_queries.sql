-- ============================================================================
-- RailCore 3.0: 32 Verified SQL Queries for Viva & DBMS Lab Demonstrations
-- ============================================================================

-- [1] DQL: List all stations in Karnataka ordered by platform count
SELECT station_code, station_name, railway_zone, num_platforms
FROM stations
WHERE state = 'Karnataka'
ORDER BY num_platforms DESC;

-- [2] INNER JOIN: Full route timetable for Train 20608 (MYS -> MAS Vande Bharat)
SELECT trs.stop_sequence_number AS seq, s.station_code, s.station_name,
       trs.arrival_time, trs.departure_time, trs.distance_from_origin_km AS km, trs.platform_number
FROM train_route_stops trs
INNER JOIN stations s ON trs.station_code = s.station_code
WHERE trs.train_number = 20608
ORDER BY trs.stop_sequence_number;

-- [3] Segment Reuse Proof: Show two distinct passengers sharing Seat 12 on Train 20608
SELECT b.pnr_number, bp.passenger_name, b.boarding_station, b.destination_station,
       sa.leg_seq, c.coach_designator, be.berth_number, sa.status
FROM seat_allocations sa
JOIN booking_passengers bp ON sa.passenger_id = bp.passenger_id
JOIN bookings b ON bp.pnr_number = b.pnr_number
JOIN berths be ON sa.berth_id = be.berth_id
JOIN coaches c ON be.coach_id = c.coach_id
WHERE sa.run_id = 1 AND be.berth_id = 5
ORDER BY sa.leg_seq;

-- [4] Negative Filter Verification: Query released or non-existent lock status
SELECT * FROM seat_allocations WHERE status = 'RELEASED';

-- [5] Aggregation & GROUP BY: Revenue and passenger breakdown per train
SELECT t.train_number, t.train_name, COUNT(DISTINCT b.pnr_number) AS pnr_count,
       COUNT(bp.passenger_id) AS passengers,
       ROUND(SUM(bp.fare_paise) / 100.0, 2) AS gross_revenue_inr
FROM trains t
LEFT JOIN train_runs tr ON t.train_number = tr.train_number
LEFT JOIN bookings b ON tr.run_id = b.run_id
LEFT JOIN booking_passengers bp ON b.pnr_number = bp.pnr_number
GROUP BY t.train_number, t.train_name
ORDER BY gross_revenue_inr DESC;

-- [6] HAVING Clause: Trains with total collected revenue > ₹1,000
SELECT t.train_number, t.train_name, ROUND(SUM(bp.fare_paise) / 100.0, 2) AS revenue_inr
FROM trains t
JOIN train_runs tr ON t.train_number = tr.train_number
JOIN bookings b ON tr.run_id = b.run_id
JOIN booking_passengers bp ON b.pnr_number = bp.pnr_number
GROUP BY t.train_number, t.train_name
HAVING SUM(bp.fare_paise) > 100000;

-- [7] Subquery: Find passengers paying above the average ticket fare
SELECT pnr_number, passenger_name, ROUND(fare_paise / 100.0, 2) AS fare_inr
FROM booking_passengers
WHERE fare_paise > (SELECT AVG(fare_paise) FROM booking_passengers);

-- [8] Correlated Subquery: Berths that have ZERO active BOOKED allocations on Run 1
SELECT c.coach_designator, b.berth_number, b.berth_type
FROM berths b
JOIN coaches c ON b.coach_id = c.coach_id
WHERE c.train_number = 20608
  AND NOT EXISTS (
      SELECT 1 FROM seat_allocations sa
      WHERE sa.berth_id = b.berth_id AND sa.run_id = 1 AND sa.status = 'BOOKED'
  );

-- [9] CTE (Common Table Expression): Segment occupancy per route leg for Train 20608 Run 1
WITH leg_counts AS (
    SELECT leg_seq, COUNT(*) AS booked_berths
    FROM seat_allocations
    WHERE run_id = 1 AND status = 'BOOKED'
    GROUP BY leg_seq
)
SELECT trs.stop_sequence_number AS leg_seq, trs.station_code AS from_stn,
       COALESCE(lc.booked_berths, 0) AS occupied_seats
FROM train_route_stops trs
LEFT JOIN leg_counts lc ON trs.stop_sequence_number = lc.leg_seq
WHERE trs.train_number = 20608 AND trs.departure_time IS NOT NULL;

-- [10] Set Operation UNION: All stations served by either Vande Bharat 20608 or Rajdhani 22691
SELECT station_code FROM train_route_stops WHERE train_number = 20608
UNION
SELECT station_code FROM train_route_stops WHERE train_number = 22691;

-- [11] Set Operation INTERSECT: Stations served by BOTH 20608 and 12028
SELECT station_code FROM train_route_stops WHERE train_number = 20608
INTERSECT
SELECT station_code FROM train_route_stops WHERE train_number = 12028;

-- [12] Set Operation EXCEPT: Stations served by 20608 but NOT 12028
SELECT station_code FROM train_route_stops WHERE train_number = 20608
EXCEPT
SELECT station_code FROM train_route_stops WHERE train_number = 12028;

-- [13] Relational Division Equivalent: Trains that stop at ALL stations in {'SBC', 'MAS'}
SELECT t.train_number, t.train_name
FROM trains t
WHERE NOT EXISTS (
    SELECT s.station_code FROM stations s WHERE s.station_code IN ('SBC', 'MAS')
    EXCEPT
    SELECT trs.station_code FROM train_route_stops trs WHERE trs.train_number = t.train_number
);

-- [14] View Query: Complete PNR Status
SELECT * FROM vw_pnr_complete_status WHERE pnr_number = '2345678905';

-- [15] View Query: NTES Station Digital Display Board for SBC
SELECT * FROM vw_station_display_board WHERE station_code = 'SBC';

-- [16] View Query: Railway Revenue Analytics
SELECT * FROM vw_railway_revenue_analytics;

-- [17] View Query: Segment Utilization
SELECT * FROM vw_segment_utilization WHERE run_id = 1;

-- [18] EXPLAIN QUERY PLAN: Index usage on seat_allocations
EXPLAIN QUERY PLAN
SELECT * FROM seat_allocations WHERE run_id = 1 AND berth_id = 5 AND status = 'BOOKED';

-- [19] DML INSERT (Teacher/Sandbox): Add a new station
INSERT INTO stations (station_code, station_name, railway_zone, city, state, num_platforms, latitude, longitude)
VALUES ('BNC', 'Bengaluru Cantonment', 'South Western Railway', 'Bengaluru', 'Karnataka', 4, 12.9938, 77.5979);

-- [20] DML UPDATE (Teacher/Sandbox): Update Chair Car base fare rate
UPDATE fare_rules SET base_rate_paise_per_km = 185 WHERE train_type = 'Vande_Bharat' AND class_code = 'CC';

-- [21] Trigger Test: Cancel PNR 2345678905 and watch RAC 1 -> CNF & WL 1 -> RAC!
UPDATE booking_passengers SET current_status = 'CAN' WHERE passenger_id = 3;

-- [22] Verify Trigger Side-Effects in Audit Log
SELECT * FROM promotion_audit_logs ORDER BY audit_id DESC;

-- [23] TCL Transaction & ROLLBACK Test
BEGIN;
DELETE FROM stations WHERE station_code = 'HWH';
SELECT COUNT(*) AS count_during_tx FROM stations;
ROLLBACK;
SELECT COUNT(*) AS count_after_rollback FROM stations;

-- [24] Constraint Violation Test (Expected Error: CHECK constraint failed)
-- INSERT INTO stations VALUES ('BAD', 'Bad Station', 'SR', 'Test', 'TN', -2, 10.0, 80.0);

-- [25] Overlapping Seat Allocation Test (Expected Error: UNIQUE constraint failed: uq_active_seat_leg)
-- INSERT INTO seat_allocations (run_id, berth_id, leg_seq, passenger_id, status) VALUES (1, 5, 1, 2, 'BOOKED');

-- [26] Left Join: Users and their booking count (including users with 0 bookings)
SELECT u.user_id, u.full_name, u.role, COUNT(b.pnr_number) AS total_bookings
FROM users u
LEFT JOIN bookings b ON u.user_id = b.user_id
GROUP BY u.user_id, u.full_name, u.role;

-- [27] Window Function: Rank trains by base speed
SELECT train_number, train_name, base_speed_kmph,
       RANK() OVER (ORDER BY base_speed_kmph DESC) AS speed_rank
FROM trains;

-- [28] Calculate Distance & Estimated Travel Time between MYS and MAS on 20608
SELECT t.train_number, t.train_name,
       (d.distance_from_origin_km - o.distance_from_origin_km) AS segment_km,
       o.departure_time, d.arrival_time
FROM trains t
JOIN train_route_stops o ON t.train_number = o.train_number AND o.station_code = 'MYS'
JOIN train_route_stops d ON t.train_number = d.train_number AND d.station_code = 'MAS'
WHERE o.stop_sequence_number < d.stop_sequence_number;

-- [29] Senior Citizen Lower Berth Allocation Check
SELECT bp.pnr_number, bp.passenger_name, bp.age, be.berth_type, c.coach_designator, be.berth_number
FROM booking_passengers bp
JOIN berths be ON bp.allocated_berth_id = be.berth_id
JOIN coaches c ON be.coach_id = c.coach_id
WHERE bp.age >= 60;

-- [30] Payment & Refund Reconciliation
SELECT p.pnr_number, p.payment_method,
       ROUND(p.amount_paise / 100.0, 2) AS paid_inr,
       ROUND(p.refund_paise / 100.0, 2) AS refunded_inr,
       p.payment_status
FROM payments p
ORDER BY p.txn_timestamp DESC;

-- [31] Find all trains operating on Wednesdays (bit index 3 = '1')
SELECT train_number, train_name, running_days_bitmask
FROM trains
WHERE substr(running_days_bitmask, 3, 1) = '1';

-- [32] Schema Metadata Introspection (SQLite Catalog)
SELECT type, name, tbl_name FROM sqlite_master WHERE type IN ('table', 'view', 'trigger', 'index') ORDER BY type, name;
