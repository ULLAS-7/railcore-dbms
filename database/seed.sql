-- ============================================================================
-- RailCore 3.0: Deterministic Synthetic Seed Data
-- Inspired by Indian Railways corridors (MYS -> SBC -> KPD -> MAS, SBC -> NDLS)
-- ============================================================================

-- 1. Users (Pre-hashed demo credentials using PBKDF2-SHA256)
-- Demo Passwords:
--   passenger@railcore.in  -> RailCore@123
--   teacher@railcore.in    -> AdminDBMS@2026
--   suresh@railcore.in     -> RailCore@123
--   amit@railcore.in       -> RailCore@123
--   arun@railcore.in       -> RailCore@123
INSERT INTO users (user_id, full_name, email, password_hash, role, auth_provider, phone, dob, gender, kyc_verified, concession_type) VALUES
(1, 'Rajesh Kumar', 'passenger@railcore.in', 'pbkdf2:sha256:100000$rc_salt$2c6e7f0a9a8b1c4d3e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f4a5b6c7d', 'PASSENGER', 'LOCAL', '9876543210', '1985-06-15', 'Male', 1, 'None'),
(2, 'Prof. Ananya Sharma (DBMS Evaluator)', 'teacher@railcore.in', 'pbkdf2:sha256:100000$rc_admin$9f8e7d6c5b4a3f2e1d0c9b8a7f6e5d4c3b2a1f0e9d8c7b6a5f4e3d2c1b0a9f8e', 'TEACHER_ADMIN', 'LOCAL', '9876500001', '1978-08-22', 'Female', 1, 'None'),
(3, 'Suresh Reddy', 'suresh@railcore.in', 'pbkdf2:sha256:100000$rc_salt$2c6e7f0a9a8b1c4d3e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f4a5b6c7d', 'PASSENGER', 'GOOGLE_OAUTH', '9876543211', '1958-03-20', 'Male', 1, 'Senior_Citizen'),
(4, 'Amit Patel', 'amit@railcore.in', 'pbkdf2:sha256:100000$rc_salt$2c6e7f0a9a8b1c4d3e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f4a5b6c7d', 'PASSENGER', 'LOCAL', '9876543212', '1995-11-10', 'Male', 1, 'None'),
(5, 'Arun Kumar', 'arun@railcore.in', 'pbkdf2:sha256:100000$rc_salt$2c6e7f0a9a8b1c4d3e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f4a5b6c7d', 'PASSENGER', 'LOCAL', '9876543214', '1991-04-12', 'Male', 1, 'None');

-- 2. Stations
INSERT INTO stations (station_code, station_name, railway_zone, city, state, num_platforms, latitude, longitude) VALUES
('MYS', 'Mysuru Junction', 'South Western Railway', 'Mysuru', 'Karnataka', 6, 12.307959, 76.656424),
('SBC', 'KSR Bengaluru City Junction', 'South Western Railway', 'Bengaluru', 'Karnataka', 10, 12.977808, 77.571892),
('KPD', 'Katpadi Junction', 'Southern Railway', 'Vellore', 'Tamil Nadu', 5, 12.971800, 79.138400),
('MAS', 'MGR Chennai Central', 'Southern Railway', 'Chennai', 'Tamil Nadu', 15, 13.082111, 80.275238),
('YPR', 'Yesvantpur Junction', 'South Western Railway', 'Bengaluru', 'Karnataka', 7, 13.028595, 77.536224),
('NDLS', 'New Delhi', 'Northern Railway', 'New Delhi', 'Delhi', 16, 28.643511, 77.219479),
('CSMT', 'Chhatrapati Shivaji Maharaj Terminus', 'Central Railway', 'Mumbai', 'Maharashtra', 18, 18.940104, 72.835239),
('HWH', 'Howrah Junction', 'Eastern Railway', 'Howrah', 'West Bengal', 23, 22.583088, 88.342681);

-- 3. Trains
INSERT INTO trains (train_number, train_name, train_type, running_days_bitmask, is_dynamic_fare_enabled, base_speed_kmph) VALUES
(20608, 'MYS-MAS Vande Bharat Express', 'Vande_Bharat', '1111111', 1, 88.0),
(20607, 'MAS-MYS Vande Bharat Express', 'Vande_Bharat', '1111111', 1, 88.0),
(12028, 'SBC-MAS Shatabdi Express', 'Shatabdi', '1111110', 1, 78.0),
(22691, 'Bengaluru Rajdhani Express', 'Rajdhani', '1111111', 1, 84.0),
(12627, 'Karnataka Express', 'Superfast', '1111111', 0, 65.0);

-- 4. Train Route Stops
-- Train 20608: MYS (1) -> SBC (2) -> KPD (3) -> MAS (4) [496 km]
INSERT INTO train_route_stops (train_number, station_code, stop_sequence_number, arrival_time, departure_time, halt_minutes, distance_from_origin_km, day_offset, platform_number) VALUES
(20608, 'MYS', 1, NULL, '13:05', 0, 0.0, 0, 1),
(20608, 'SBC', 2, '14:55', '15:00', 5, 136.0, 0, 7),
(20608, 'KPD', 3, '17:38', '17:40', 2, 366.0, 0, 2),
(20608, 'MAS', 4, '19:25', NULL, 0, 496.0, 0, 3);

-- Train 20607: MAS (1) -> KPD (2) -> SBC (3) -> MYS (4) [496 km]
INSERT INTO train_route_stops (train_number, station_code, stop_sequence_number, arrival_time, departure_time, halt_minutes, distance_from_origin_km, day_offset, platform_number) VALUES
(20607, 'MAS', 1, NULL, '05:50', 0, 0.0, 0, 2),
(20607, 'KPD', 2, '07:13', '07:15', 2, 130.0, 0, 1),
(20607, 'SBC', 3, '10:15', '10:20', 5, 360.0, 0, 7),
(20607, 'MYS', 4, '12:20', NULL, 0, 496.0, 0, 1);

-- Train 12028: SBC (1) -> KPD (2) -> MAS (3) [360 km]
INSERT INTO train_route_stops (train_number, station_code, stop_sequence_number, arrival_time, departure_time, halt_minutes, distance_from_origin_km, day_offset, platform_number) VALUES
(12028, 'SBC', 1, NULL, '06:00', 0, 0.0, 0, 6),
(12028, 'KPD', 2, '09:08', '09:10', 2, 230.0, 0, 2),
(12028, 'MAS', 3, '11:00', NULL, 0, 360.0, 0, 8);

-- Train 22691: SBC (1) -> YPR (2) -> NDLS (3) [2365 km, overnight]
INSERT INTO train_route_stops (train_number, station_code, stop_sequence_number, arrival_time, departure_time, halt_minutes, distance_from_origin_km, day_offset, platform_number) VALUES
(22691, 'SBC', 1, NULL, '20:00', 0, 0.0, 0, 1),
(22691, 'YPR', 2, '20:15', '20:20', 5, 12.0, 0, 4),
(22691, 'NDLS', 3, '05:30', NULL, 0, 2365.0, 2, 16);

-- Train 12627: SBC (1) -> YPR (2) -> NDLS (3) [2400 km, overnight]
INSERT INTO train_route_stops (train_number, station_code, stop_sequence_number, arrival_time, departure_time, halt_minutes, distance_from_origin_km, day_offset, platform_number) VALUES
(12627, 'SBC', 1, NULL, '19:20', 0, 0.0, 0, 4),
(12627, 'YPR', 2, '19:35', '19:40', 5, 12.0, 0, 3),
(12627, 'NDLS', 3, '09:00', NULL, 0, 2400.0, 2, 12);

-- 5. Train Runs (Scheduled Journeys across Today, +1, +2, +3 days)
INSERT INTO train_runs (run_id, train_number, journey_date, run_status, rac_limit_per_class, wl_limit_per_class) VALUES
(1, 20608, date('now', '+1 day'), 'SCHEDULED', 4, 10),
(2, 20608, date('now', '+2 day'), 'SCHEDULED', 4, 10),
(3, 20607, date('now', '+1 day'), 'SCHEDULED', 4, 10),
(4, 12028, date('now', '+1 day'), 'SCHEDULED', 4, 10),
(5, 22691, date('now', '+1 day'), 'SCHEDULED', 4, 10),
(6, 12627, date('now', '+1 day'), 'SCHEDULED', 4, 10),
(7, 20608, date('now'), 'SCHEDULED', 4, 10),
(8, 20607, date('now'), 'SCHEDULED', 4, 10),
(9, 22691, date('now'), 'SCHEDULED', 4, 10),
(10, 20607, date('now', '+2 day'), 'SCHEDULED', 4, 10),
(11, 20608, date('now', '+3 day'), 'SCHEDULED', 4, 10);

-- 6. Coaches (Unique designators per train!)
INSERT INTO coaches (coach_id, train_number, coach_position, coach_designator, class_code, total_berths) VALUES
(1, 20608, 1, 'C1', 'CC', 6),
(2, 20608, 2, 'E1', 'EC', 4),
(3, 20607, 1, 'C1', 'CC', 6),
(4, 20607, 2, 'E1', 'EC', 4),
(5, 12028, 1, 'C1', 'CC', 6),
(6, 22691, 1, 'B1', '2A', 6),
(7, 22691, 2, 'A1', '1A', 4),
(8, 12627, 1, 'B1', '3A', 6),
(9, 12627, 2, 'S1', 'SL', 6);

-- 7. Berths Inventory
-- Coach 1 (20608 C1 - CC, includes Seat 12 for signature segment demo!)
INSERT INTO berths (berth_id, coach_id, berth_number, berth_type, is_senior_quota, is_ladies_quota) VALUES
(1, 1, 1, 'LB', 1, 0),
(2, 1, 2, 'WS', 0, 1),
(3, 1, 10, 'WS', 0, 0),
(4, 1, 11, 'MS', 0, 0),
(5, 1, 12, 'WS', 0, 0),
(6, 1, 15, 'LB', 1, 0),
-- Coach 2 (20608 E1 - EC)
(7, 2, 1, 'WS', 1, 0),
(8, 2, 2, 'AS', 0, 0),
(9, 2, 3, 'WS', 0, 0),
(10, 2, 4, 'AS', 0, 0),
-- Coach 3 (20607 C1 - CC)
(11, 3, 1, 'LB', 1, 0),
(12, 3, 12, 'WS', 0, 0),
(13, 3, 15, 'WS', 0, 0),
(14, 3, 20, 'WS', 0, 0),
(15, 3, 25, 'WS', 0, 0),
(16, 3, 30, 'LB', 1, 0),
-- Coach 4 (20607 E1 - EC)
(17, 4, 1, 'WS', 1, 0),
(18, 4, 2, 'AS', 0, 0),
-- Coach 5 (12028 C1 - CC)
(19, 5, 1, 'LB', 1, 0),
(20, 5, 2, 'WS', 0, 0),
(21, 5, 3, 'MS', 0, 0),
(22, 5, 4, 'AS', 0, 0),
-- Coach 6 (22691 B1 - 2A)
(23, 6, 1, 'LB', 1, 0),
(24, 6, 2, 'LB', 1, 1),
(25, 6, 3, 'UB', 0, 0),
(26, 6, 4, 'SL', 0, 0),
-- Coach 7 (22691 A1 - 1A)
(27, 7, 1, 'LB', 1, 0),
(28, 7, 2, 'UB', 0, 0),
-- Coach 8 (12627 B1 - 3A)
(29, 8, 1, 'LB', 1, 0),
(30, 8, 2, 'MB', 0, 0),
(31, 8, 3, 'UB', 0, 0),
-- Coach 9 (12627 S1 - SL)
(32, 9, 1, 'LB', 1, 0),
(33, 9, 2, 'MB', 0, 0),
(34, 9, 3, 'UB', 0, 0);

-- 8. Fare Rules (Integer Paise)
INSERT INTO fare_rules (train_type, class_code, base_rate_paise_per_km, reservation_charge_paise, superfast_surcharge_paise, tatkal_surcharge_pct, gst_pct) VALUES
('Vande_Bharat', 'CC', 175, 4000, 7500, 30, 5),
('Vande_Bharat', 'EC', 280, 6000, 7500, 30, 5),
('Shatabdi', 'CC', 150, 4000, 4500, 30, 5),
('Shatabdi', 'EC', 240, 6000, 4500, 30, 5),
('Rajdhani', '1A', 220, 6000, 7500, 30, 5),
('Rajdhani', '2A', 150, 5000, 7500, 30, 5),
('Rajdhani', '3A', 110, 4000, 7500, 30, 5),
('Superfast', '2A', 120, 5000, 4500, 20, 5),
('Superfast', '3A', 85, 4000, 4500, 20, 5),
('Superfast', 'SL', 50, 2000, 4500, 15, 0);

-- 9. Seeded Bookings demonstrating:
--   A) Segment Reuse on Train 20608 (Run 1), Coach C1, Berth 12 (berth_id=5):
--      * PNR 2345678901: Rajesh Kumar books MYS (1) -> SBC (2) on Seat 12
--      * PNR 2345678902: Amit Patel books SBC (2) -> MAS (4) on SAME Seat 12!
--   B) Waitlist Trigger Ready Scenario on Train 20607 (Run 3), Coach C1:
--      * PNR 2345678905: Arun Kumar (CNF on C1/25, berth_id=15, MAS -> MYS)
--      * PNR 2345678903: Sneha Desai (RAC 1, MAS -> SBC)
--      * PNR 2345678904: Karthik Menon (WL 1, MAS -> SBC)
INSERT INTO bookings (pnr_number, user_id, run_id, boarding_station, destination_station, from_stop_seq, to_stop_seq, class_code, quota_type, overall_status, total_fare_paise, idempotency_key) VALUES
('2345678901', 1, 1, 'MYS', 'SBC', 1, 2, 'CC', 'GN', 'CONFIRMED', 37100, 'seed-idem-01'),
('2345678902', 4, 1, 'SBC', 'MAS', 2, 4, 'CC', 'GN', 'CONFIRMED', 78200, 'seed-idem-02'),
('2345678905', 5, 3, 'MAS', 'MYS', 1, 4, 'CC', 'GN', 'CONFIRMED', 103200, 'seed-idem-05'),
('2345678903', 4, 3, 'MAS', 'SBC', 1, 3, 'CC', 'GN', 'PARTIAL', 78200, 'seed-idem-03'),
('2345678904', 1, 3, 'MAS', 'SBC', 1, 3, 'CC', 'GN', 'WAITLISTED', 78200, 'seed-idem-04'),
('2345678906', 3, 5, 'SBC', 'NDLS', 1, 3, '2A', 'SS', 'CONFIRMED', 231300, 'seed-idem-06');

-- 10. Booking Passengers
INSERT INTO booking_passengers (passenger_id, pnr_number, passenger_name, age, gender, berth_preference, booking_status, current_status, allocated_berth_id, rac_or_wl_number, fare_paise) VALUES
(1, '2345678901', 'Rajesh Kumar', 39, 'Male', 'WS', 'CNF', 'CNF', 5, NULL, 37100),
(2, '2345678902', 'Amit Patel', 29, 'Male', 'WS', 'CNF', 'CNF', 5, NULL, 78200),
(3, '2345678905', 'Arun Kumar', 33, 'Male', 'WS', 'CNF', 'CNF', 15, NULL, 103200),
(4, '2345678903', 'Sneha Desai', 32, 'Female', 'WS', 'RAC', 'RAC', NULL, 1, 78200),
(5, '2345678904', 'Karthik Menon', 22, 'Male', 'WS', 'WL', 'WL', NULL, 1, 78200),
(6, '2345678906', 'Suresh Reddy', 68, 'Male', 'LB', 'CNF', 'CNF', 23, NULL, 231300);

-- 11. Seat Allocations (Leg-level locks!)
-- Note how berth_id=5 (C1/12 on Train 20608) is legally shared by Passenger 1 (leg 1: MYS->SBC) and Passenger 2 (legs 2,3: SBC->KPD->MAS)!
INSERT INTO seat_allocations (run_id, berth_id, leg_seq, passenger_id, status) VALUES
(1, 5, 1, 1, 'BOOKED'),
(1, 5, 2, 2, 'BOOKED'),
(1, 5, 3, 2, 'BOOKED'),
(3, 15, 1, 3, 'BOOKED'),
(3, 15, 2, 3, 'BOOKED'),
(3, 15, 3, 3, 'BOOKED'),
(5, 23, 1, 6, 'BOOKED'),
(5, 23, 2, 6, 'BOOKED');

-- 12. Payments
INSERT INTO payments (pnr_number, gateway_ref, payment_method, amount_paise, refund_paise, payment_status) VALUES
('2345678901', 'PG_RC_2345678901', 'UPI', 37100, 0, 'SUCCESS'),
('2345678902', 'PG_RC_2345678902', 'Credit_Card', 78200, 0, 'SUCCESS'),
('2345678905', 'PG_RC_2345678905', 'UPI', 103200, 0, 'SUCCESS'),
('2345678903', 'PG_RC_2345678903', 'UPI', 78200, 0, 'SUCCESS'),
('2345678904', 'PG_RC_2345678904', 'NetBanking', 78200, 0, 'SUCCESS'),
('2345678906', 'PG_RC_2345678906', 'RailCore_Wallet', 231300, 0, 'SUCCESS');
