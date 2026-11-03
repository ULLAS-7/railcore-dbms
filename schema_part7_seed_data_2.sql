-- Berths Inventory (Sample for Coach C1 of Train 20607 - Chair Car)
INSERT INTO berths_inventory (coach_id, berth_number, berth_type, is_senior_citizen_quota, is_ladies_quota)
SELECT coach_id, 'WS' || n, 'WS', 
       CASE WHEN n <= 4 THEN TRUE ELSE FALSE END,
       CASE WHEN n BETWEEN 5 AND 12 THEN TRUE ELSE FALSE END
FROM train_coaches, generate_series(1, 39) n
WHERE train_number = 20607 AND coach_designator = 'C1';

INSERT INTO berths_inventory (coach_id, berth_number, berth_type, is_senior_citizen_quota, is_ladies_quota)
SELECT coach_id, 'AS' || n, 'AS', FALSE, FALSE
FROM train_coaches, generate_series(1, 39) n
WHERE train_number = 20607 AND coach_designator = 'C1';

-- Berths for Coach B1 of Train 22691 (2A Sleeper)
INSERT INTO berths_inventory (coach_id, berth_number, berth_type, is_senior_citizen_quota, is_ladies_quota)
SELECT coach_id, 
       CASE 
           WHEN n % 8 = 1 THEN 'LB' || CEIL(n/8.0)::INTEGER
           WHEN n % 8 = 2 THEN 'MB' || CEIL(n/8.0)::INTEGER
           WHEN n % 8 = 3 THEN 'UB' || CEIL(n/8.0)::INTEGER
           WHEN n % 8 = 4 THEN 'SL' || CEIL(n/8.0)::INTEGER
           WHEN n % 8 = 5 THEN 'SU' || CEIL(n/8.0)::INTEGER
           WHEN n % 8 = 6 THEN 'LB' || CEIL(n/8.0)::INTEGER
           WHEN n % 8 = 7 THEN 'MB' || CEIL(n/8.0)::INTEGER
           ELSE 'UB' || CEIL(n/8.0)::INTEGER
       END,
       CASE 
           WHEN n % 8 IN (1, 4) THEN 'LB'
           WHEN n % 8 IN (2, 7) THEN 'MB'
           WHEN n % 8 IN (3, 0) THEN 'UB'
           WHEN n % 8 = 5 THEN 'SL'
           ELSE 'SU'
       END,
       CASE WHEN n <= 8 THEN TRUE ELSE FALSE END,
       CASE WHEN n BETWEEN 9 AND 16 THEN TRUE ELSE FALSE END
FROM train_coaches, generate_series(1, 46) n
WHERE train_number = 22691 AND coach_designator = 'B1';

-- Passenger Users (15+ realistic users)
INSERT INTO passengers_users (full_name, email, phone, dob, gender, kyc_verified, concession_type) VALUES
('Rajesh Kumar', 'rajesh.kumar@email.com', '9876543210', '1985-03-15', 'Male', TRUE, 'None'),
('Priya Sharma', 'priya.sharma@email.com', '9876543211', '1990-07-22', 'Female', TRUE, 'None'),
('Suresh Reddy', 'suresh.reddy@email.com', '9876543212', '1958-12-10', 'Male', TRUE, 'Senior_Citizen'),
('Lakshmi Iyer', 'lakshmi.iyer@email.com', '9876543213', '1962-05-18', 'Female', TRUE, 'Senior_Citizen'),
('Amit Patel', 'amit.patel@email.com', '9876543214', '1995-09-25', 'Male', TRUE, 'None'),
('Sneha Desai', 'sneha.desai@email.com', '9876543215', '1992-11-30', 'Female', TRUE, 'None'),
('Vikram Singh', 'vikram.singh@email.com', '9876543216', '1988-04-12', 'Male', TRUE, 'Defense'),
('Anita Rao', 'anita.rao@email.com', '9876543217', '1975-08-20', 'Female', TRUE, 'None'),
('Karthik Menon', 'karthik.menon@email.com', '9876543218', '2002-01-05', 'Male', TRUE, 'Student'),
('Deepa Nair', 'deepa.nair@email.com', '9876543219', '1993-06-14', 'Female', TRUE, 'None'),
('Ramesh Gupta', 'ramesh.gupta@email.com', '9876543220', '1960-10-22', 'Male', TRUE, 'Senior_Citizen'),
('Meena Krishnan', 'meena.krishnan@email.com', '9876543221', '1987-02-28', 'Female', TRUE, 'None'),
('Arun Kumar', 'arun.kumar@email.com', '9876543222', '1991-12-17', 'Male', TRUE, 'None'),
('Divya Bhat', 'divya.bhat@email.com', '9876543223', '1996-03-09', 'Female', TRUE, 'None'),
('Sanjay Varma', 'sanjay.varma@email.com', '9876543224', '1983-07-11', 'Male', TRUE, 'None'),
('Kavita Pillai', 'kavita.pillai@email.com', '9876543225', '1965-09-05', 'Female', TRUE, 'Senior_Citizen'),
('Rahul Joshi', 'rahul.joshi@email.com', '9876543226', '1994-11-23', 'Male', TRUE, 'None'),
('Pooja Mehta', 'pooja.mehta@email.com', '9876543227', '1989-04-16', 'Female', TRUE, 'None');

-- Sample PNR Bookings with mix of CNF, RAC, and WL statuses
-- Booking 1: Confirmed (Train 20607, MAS to MYS, tomorrow)
INSERT INTO pnr_bookings (pnr_number, user_id, train_number, journey_date, boarding_station, destination_station, from_stop_seq, to_stop_seq, class_code, quota_type, booking_timestamp, overall_status, total_fare_paid, chart_prepared) 
VALUES ('2345678901', 1, 20607, CURRENT_DATE + INTERVAL '1 day', 'MAS', 'MYS', 1, 4, 'CC', 'GN', CURRENT_TIMESTAMP - INTERVAL '2 days', 'CONFIRMED', 950.00, FALSE);

INSERT INTO ticket_passengers (pnr_number, passenger_name, age, gender, berth_preference, booking_status, current_status, allocated_coach, allocated_berth_number, allocated_berth_type, rac_or_wl_number, fare_component) VALUES
('2345678901', 'Rajesh Kumar', 39, 'Male', 'WS', 'CNF', 'CNF', 'C1', 'WS15', 'WS', NULL, 950.00);

-- Booking 2: Senior Citizen with Lower Berth (Train 22691, confirmed)
INSERT INTO pnr_bookings (pnr_number, user_id, train_number, journey_date, boarding_station, destination_station, from_stop_seq, to_stop_seq, class_code, quota_type, booking_timestamp, overall_status, total_fare_paid, chart_prepared) 
VALUES ('2345678902', 3, 22691, CURRENT_DATE + INTERVAL '3 days', 'SBC', 'NDLS', 1, 2, '2A', 'SS', CURRENT_TIMESTAMP - INTERVAL '5 days', 'CONFIRMED', 2050.00, FALSE);

INSERT INTO ticket_passengers (pnr_number, passenger_name, age, gender, berth_preference, booking_status, current_status, allocated_coach, allocated_berth_number, allocated_berth_type, rac_or_wl_number, fare_component) VALUES
('2345678902', 'Suresh Reddy', 66, 'Male', 'LB', 'CNF', 'CNF', 'B1', 'LB1', 'LB', NULL, 1025.00),
('2345678902', 'Lakshmi Iyer', 62, 'Female', 'LB', 'CNF', 'CNF', 'B1', 'LB2', 'LB', NULL, 1025.00);

-- Booking 3: Partial Confirmation (1 CNF, 1 RAC)
INSERT INTO pnr_bookings (pnr_number, user_id, train_number, journey_date, boarding_station, destination_station, from_stop_seq, to_stop_seq, class_code, quota_type, booking_timestamp, overall_status, total_fare_paid, chart_prepared) 
VALUES ('2345678903', 5, 20607, CURRENT_DATE + INTERVAL '1 day', 'MAS', 'SBC', 1, 2, 'CC', 'GN', CURRENT_TIMESTAMP - INTERVAL '1 day', 'PARTIAL', 1300.00, FALSE);

INSERT INTO ticket_passengers (pnr_number, passenger_name, age, gender, berth_preference, booking_status, current_status, allocated_coach, allocated_berth_number, allocated_berth_type, rac_or_wl_number, fare_component) VALUES
('2345678903', 'Amit Patel', 29, 'Male', 'WS', 'CNF', 'CNF', 'C1', 'WS20', 'WS', NULL, 650.00),
('2345678903', 'Sneha Desai', 32, 'Female', 'WS', 'RAC', 'RAC', NULL, NULL, NULL, 1, 650.00);

-- Booking 4: Waitlisted
INSERT INTO pnr_bookings (pnr_number, user_id, train_number, journey_date, boarding_station, destination_station, from_stop_seq, to_stop_seq, class_code, quota_type, booking_timestamp, overall_status, total_fare_paid, chart_prepared) 
VALUES ('2345678904', 9, 20607, CURRENT_DATE + INTERVAL '1 day', 'SBC', 'MYS', 2, 4, 'CC', 'GN', CURRENT_TIMESTAMP - INTERVAL '6 hours', 'WAITLISTED', 550.00, FALSE);

INSERT INTO ticket_passengers (pnr_number, passenger_name, age, gender, berth_preference, booking_status, current_status, allocated_coach, allocated_berth_number, allocated_berth_type, rac_or_wl_number, fare_component) VALUES
('2345678904', 'Karthik Menon', 22, 'Male', 'WS', 'WL', 'WL', NULL, NULL, NULL, 1, 550.00);

-- Booking 5: Another Confirmed (to be cancelled for testing trigger)
INSERT INTO pnr_bookings (pnr_number, user_id, train_number, journey_date, boarding_station, destination_station, from_stop_seq, to_stop_seq, class_code, quota_type, booking_timestamp, overall_status, total_fare_paid, chart_prepared) 
VALUES ('2345678905', 13, 20607, CURRENT_DATE + INTERVAL '1 day', 'MAS', 'MYS', 1, 4, 'CC', 'GN', CURRENT_TIMESTAMP - INTERVAL '3 days', 'CONFIRMED', 950.00, FALSE);

INSERT INTO ticket_passengers (pnr_number, passenger_name, age, gender, berth_preference, booking_status, current_status, allocated_coach, allocated_berth_number, allocated_berth_type, rac_or_wl_number, fare_component) VALUES
('2345678905', 'Arun Kumar', 33, 'Male', 'WS', 'CNF', 'CNF', 'C1', 'WS25', 'WS', NULL, 950.00);

-- Berth Segment Locks for confirmed bookings
INSERT INTO berth_segment_locks (train_number, journey_date, berth_id, from_stop_seq, to_stop_seq, ticket_passenger_id, lock_status)
SELECT 20607, CURRENT_DATE + INTERVAL '1 day', bi.berth_id, 1, 4, tp.ticket_passenger_id, 'BOOKED'
FROM ticket_passengers tp
JOIN pnr_bookings pb ON tp.pnr_number = pb.pnr_number
JOIN berths_inventory bi ON bi.berth_number = tp.allocated_berth_number
JOIN train_coaches tc ON bi.coach_id = tc.coach_id
WHERE tp.pnr_number IN ('2345678901', '2345678905') 
  AND tp.current_status = 'CNF'
  AND tc.train_number = 20607;

INSERT INTO berth_segment_locks (train_number, journey_date, berth_id, from_stop_seq, to_stop_seq, ticket_passenger_id, lock_status)
SELECT 22691, CURRENT_DATE + INTERVAL '3 days', bi.berth_id, 1, 2, tp.ticket_passenger_id, 'BOOKED'
FROM ticket_passengers tp
JOIN pnr_bookings pb ON tp.pnr_number = pb.pnr_number
JOIN berths_inventory bi ON bi.berth_number = tp.allocated_berth_number
JOIN train_coaches tc ON bi.coach_id = tc.coach_id
WHERE tp.pnr_number = '2345678902'
  AND tp.current_status = 'CNF'
  AND tc.train_number = 22691;

INSERT INTO berth_segment_locks (train_number, journey_date, berth_id, from_stop_seq, to_stop_seq, ticket_passenger_id, lock_status)
SELECT 20607, CURRENT_DATE + INTERVAL '1 day', bi.berth_id, 1, 2, tp.ticket_passenger_id, 'BOOKED'
FROM ticket_passengers tp
JOIN pnr_bookings pb ON tp.pnr_number = pb.pnr_number
JOIN berths_inventory bi ON bi.berth_number = tp.allocated_berth_number
JOIN train_coaches tc ON bi.coach_id = tc.coach_id
WHERE tp.pnr_number = '2345678903'
  AND tp.current_status = 'CNF'
  AND tc.train_number = 20607;

-- Payment Transactions
INSERT INTO payment_transactions (pnr_number, payment_gateway_ref, payment_method, amount_charged, refund_amount, payment_status, txn_timestamp) VALUES
('2345678901', 'PGREF2345678901', 'UPI', 950.00, 0, 'SUCCESS', CURRENT_TIMESTAMP - INTERVAL '2 days'),
('2345678902', 'PGREF2345678902', 'Credit_Card', 2050.00, 0, 'SUCCESS', CURRENT_TIMESTAMP - INTERVAL '5 days'),
('2345678903', 'PGREF2345678903', 'NetBanking', 1300.00, 0, 'SUCCESS', CURRENT_TIMESTAMP - INTERVAL '1 day'),
('2345678904', 'PGREF2345678904', 'UPI', 550.00, 0, 'SUCCESS', CURRENT_TIMESTAMP - INTERVAL '6 hours'),
('2345678905', 'PGREF2345678905', 'IRCTC_Wallet', 950.00, 0, 'SUCCESS', CURRENT_TIMESTAMP - INTERVAL '3 days');

-- ========================================
-- TEST QUERY: Simulate Cancellation to Trigger Auto-Promotion
-- ========================================
-- To test the trigger, run this query:
-- UPDATE ticket_passengers SET current_status = 'CAN' WHERE pnr_number = '2345678905';
-- This should promote RAC 1 (Sneha Desai from PNR 2345678903) to CNF
-- and WL 1 (Karthik Menon from PNR 2345678904) to RAC
-- Check waitlist_promotion_audit_log table after running!

