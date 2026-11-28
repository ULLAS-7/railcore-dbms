-- ============================================================================
-- RailCore 3.0: Analytical & Operational Views
-- ============================================================================

-- 1. Complete PNR Status View
CREATE VIEW IF NOT EXISTS vw_pnr_complete_status AS
SELECT
    b.pnr_number,
    b.user_id,
    u.full_name AS booked_by,
    tr.run_id,
    tr.journey_date,
    tr.run_status,
    t.train_number,
    t.train_name,
    t.train_type,
    b.boarding_station,
    s1.station_name AS boarding_station_name,
    b.destination_station,
    s2.station_name AS destination_station_name,
    trs1.departure_time AS boarding_departure,
    trs2.arrival_time AS destination_arrival,
    b.from_stop_seq,
    b.to_stop_seq,
    b.class_code,
    b.quota_type,
    b.overall_status,
    ROUND(b.total_fare_paise / 100.0, 2) AS total_fare_inr,
    bp.passenger_id,
    bp.passenger_name,
    bp.age,
    bp.gender,
    bp.booking_status,
    bp.current_status,
    c.coach_designator,
    be.berth_number,
    be.berth_type,
    bp.rac_or_wl_number,
    ROUND(bp.fare_paise / 100.0, 2) AS passenger_fare_inr,
    p.payment_status,
    ROUND(p.refund_paise / 100.0, 2) AS refund_inr
FROM bookings b
JOIN users u ON b.user_id = u.user_id
JOIN train_runs tr ON b.run_id = tr.run_id
JOIN trains t ON tr.train_number = t.train_number
JOIN stations s1 ON b.boarding_station = s1.station_code
JOIN stations s2 ON b.destination_station = s2.station_code
JOIN booking_passengers bp ON b.pnr_number = bp.pnr_number
LEFT JOIN coaches c ON c.coach_id = (SELECT coach_id FROM berths WHERE berth_id = bp.allocated_berth_id)
LEFT JOIN berths be ON be.berth_id = bp.allocated_berth_id
LEFT JOIN train_route_stops trs1 ON trs1.train_number = t.train_number AND trs1.station_code = b.boarding_station
LEFT JOIN train_route_stops trs2 ON trs2.train_number = t.train_number AND trs2.station_code = b.destination_station
LEFT JOIN payments p ON p.pnr_number = b.pnr_number;

-- 2. Station Digital Display Board View
CREATE VIEW IF NOT EXISTS vw_station_display_board AS
SELECT
    s.station_code,
    s.station_name,
    t.train_number,
    t.train_name,
    t.train_type,
    trs.stop_sequence_number,
    trs.arrival_time,
    trs.departure_time,
    trs.halt_minutes,
    trs.platform_number,
    trs.day_offset
FROM stations s
JOIN train_route_stops trs ON s.station_code = trs.station_code
JOIN trains t ON trs.train_number = t.train_number
ORDER BY s.station_code, COALESCE(trs.departure_time, trs.arrival_time);

-- 3. Railway Revenue & Occupancy Analytics View
CREATE VIEW IF NOT EXISTS vw_railway_revenue_analytics AS
SELECT
    t.train_number,
    t.train_name,
    t.train_type,
    tr.run_id,
    tr.journey_date,
    tr.run_status,
    COUNT(DISTINCT b.pnr_number) AS total_pnrs,
    COUNT(bp.passenger_id) AS total_passengers,
    SUM(CASE WHEN bp.current_status = 'CNF' THEN 1 ELSE 0 END) AS cnf_count,
    SUM(CASE WHEN bp.current_status = 'RAC' THEN 1 ELSE 0 END) AS rac_count,
    SUM(CASE WHEN bp.current_status = 'WL' THEN 1 ELSE 0 END) AS wl_count,
    SUM(CASE WHEN bp.current_status = 'CAN' THEN 1 ELSE 0 END) AS can_count,
    ROUND(COALESCE(SUM(bp.fare_paise), 0) / 100.0, 2) AS gross_revenue_inr,
    ROUND(COALESCE((SELECT SUM(p.refund_paise) FROM payments p JOIN bookings b2 ON p.pnr_number = b2.pnr_number WHERE b2.run_id = tr.run_id), 0) / 100.0, 2) AS total_refunds_inr,
    ROUND((COALESCE(SUM(bp.fare_paise), 0) - COALESCE((SELECT SUM(p.refund_paise) FROM payments p JOIN bookings b2 ON p.pnr_number = b2.pnr_number WHERE b2.run_id = tr.run_id), 0)) / 100.0, 2) AS net_revenue_inr
FROM train_runs tr
JOIN trains t ON tr.train_number = t.train_number
LEFT JOIN bookings b ON b.run_id = tr.run_id
LEFT JOIN booking_passengers bp ON bp.pnr_number = b.pnr_number
GROUP BY t.train_number, t.train_name, t.train_type, tr.run_id, tr.journey_date, tr.run_status;

-- 4. Segment Utilization View
CREATE VIEW IF NOT EXISTS vw_segment_utilization AS
SELECT
    tr.run_id,
    t.train_number,
    t.train_name,
    tr.journey_date,
    c.class_code,
    c.coach_designator,
    be.berth_id,
    be.berth_number,
    be.berth_type,
    sa.leg_seq,
    sa.status AS allocation_status,
    bp.passenger_name,
    b.pnr_number,
    b.boarding_station,
    b.destination_station
FROM seat_allocations sa
JOIN train_runs tr ON sa.run_id = tr.run_id
JOIN trains t ON tr.train_number = t.train_number
JOIN berths be ON sa.berth_id = be.berth_id
JOIN coaches c ON be.coach_id = c.coach_id
JOIN booking_passengers bp ON sa.passenger_id = bp.passenger_id
JOIN bookings b ON bp.pnr_number = b.pnr_number;
