-- ========================================
-- PART 6: ANALYTICAL VIEWS
-- ========================================

-- View 1: Live Seat Availability Matrix
CREATE OR REPLACE VIEW vw_live_seat_availability_matrix AS
SELECT 
    t.train_number,
    t.train_name,
    tc.class_code,
    COUNT(DISTINCT bi.berth_id) as total_berths,
    t.is_dynamic_fare_enabled,
    CURRENT_DATE as query_date
FROM trains t
JOIN train_coaches tc ON t.train_number = tc.train_number
JOIN berths_inventory bi ON tc.coach_id = bi.coach_id
GROUP BY t.train_number, t.train_name, tc.class_code, t.is_dynamic_fare_enabled;

-- View 2: Complete PNR Status
CREATE OR REPLACE VIEW vw_pnr_complete_status AS
SELECT 
    pb.pnr_number,
    pb.booking_timestamp,
    pb.train_number,
    t.train_name,
    pb.journey_date,
    s1.station_name as boarding_station_name,
    s2.station_name as destination_station_name,
    pb.class_code,
    tp.passenger_name,
    tp.age,
    tp.gender,
    tp.current_status,
    tp.allocated_coach,
    tp.allocated_berth_number,
    tp.allocated_berth_type,
    tp.rac_or_wl_number,
    trs1.arrival_time as boarding_arrival_time,
    trs1.departure_time as boarding_departure_time,
    trs2.arrival_time as destination_arrival_time,
    tp.fare_component,
    pb.overall_status,
    pb.chart_prepared
FROM pnr_bookings pb
JOIN ticket_passengers tp ON pb.pnr_number = tp.pnr_number
JOIN trains t ON pb.train_number = t.train_number
JOIN stations s1 ON pb.boarding_station = s1.station_code
JOIN stations s2 ON pb.destination_station = s2.station_code
LEFT JOIN train_route_stops trs1 ON pb.train_number = trs1.train_number 
    AND pb.boarding_station = trs1.station_code
LEFT JOIN train_route_stops trs2 ON pb.train_number = trs2.train_number 
    AND pb.destination_station = trs2.station_code;

-- View 3: Station Digital Display Board
CREATE OR REPLACE VIEW vw_station_digital_display_board AS
SELECT 
    s.station_code,
    s.station_name,
    t.train_number,
    t.train_name,
    trs.arrival_time as scheduled_arrival,
    trs.departure_time as scheduled_departure,
    trs.platform_number,
    t.train_type,
    trs.day_of_journey
FROM stations s
JOIN train_route_stops trs ON s.station_code = trs.station_code
JOIN trains t ON trs.train_number = t.train_number
ORDER BY s.station_code, trs.departure_time;

-- View 4: Railway Revenue Analytics
CREATE OR REPLACE VIEW vw_railway_revenue_analytics AS
SELECT 
    pb.train_number,
    t.train_name,
    pb.journey_date,
    pb.class_code,
    COUNT(tp.ticket_passenger_id) as total_bookings,
    COUNT(CASE WHEN tp.current_status = 'CNF' THEN 1 END) as confirmed_bookings,
    COUNT(CASE WHEN tp.current_status = 'CAN' THEN 1 END) as cancelled_bookings,
    SUM(tp.fare_component) as total_revenue,
    SUM(pt.refund_amount) as refund_amount,
    SUM(tp.fare_component) - COALESCE(SUM(pt.refund_amount), 0) as net_revenue,
    ROUND(
        (COUNT(CASE WHEN tp.current_status = 'CNF' THEN 1 END)::DECIMAL / 
         NULLIF(COUNT(tp.ticket_passenger_id), 0)) * 100, 
        2
    ) as occupancy_rate,
    ROUND(
        (COUNT(CASE WHEN tp.current_status = 'CAN' THEN 1 END)::DECIMAL / 
         NULLIF(COUNT(tp.ticket_passenger_id), 0)) * 100, 
        2
    ) as cancellation_rate
FROM pnr_bookings pb
JOIN ticket_passengers tp ON pb.pnr_number = tp.pnr_number
JOIN trains t ON pb.train_number = t.train_number
LEFT JOIN payment_transactions pt ON pb.pnr_number = pt.pnr_number
GROUP BY pb.train_number, t.train_name, pb.journey_date, pb.class_code;

