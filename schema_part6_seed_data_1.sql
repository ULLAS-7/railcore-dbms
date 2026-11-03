-- ========================================
-- PART 7: SEED DATA (Realistic Indian Railways Data)
-- ========================================

-- Stations Data
INSERT INTO stations (station_code, station_name, railway_zone, city, state, num_platforms, latitude, longitude) VALUES
('SBC', 'KSR Bengaluru City Junction', 'South Western Railway', 'Bengaluru', 'Karnataka', 10, 12.977808, 77.571892),
('MYS', 'Mysuru Junction', 'South Western Railway', 'Mysuru', 'Karnataka', 6, 12.307959, 76.656424),
('MAS', 'MGR Chennai Central', 'Southern Railway', 'Chennai', 'Tamil Nadu', 15, 13.082111, 80.275238),
('YPR', 'Yesvantpur Junction', 'South Western Railway', 'Bengaluru', 'Karnataka', 7, 13.028595, 77.536224),
('NDLS', 'New Delhi', 'Northern Railway', 'Delhi', 'Delhi', 16, 28.643511, 77.219479),
('CSMT', 'Chhatrapati Shivaji Maharaj Terminus', 'Central Railway', 'Mumbai', 'Maharashtra', 18, 18.940104, 72.835239),
('BCT', 'Mumbai Central', 'Western Railway', 'Mumbai', 'Maharashtra', 12, 18.967892, 72.819753),
('HWH', 'Howrah Junction', 'Eastern Railway', 'Howrah', 'West Bengal', 23, 22.583088, 88.342681);

-- Trains Data
INSERT INTO trains (train_number, train_name, train_type, running_days_bitmask, is_dynamic_fare_enabled, base_speed_kmph) VALUES
(20607, 'MAS-MYS Vande Bharat Express', 'Vande_Bharat', '1111110', TRUE, 130.00),
(12627, 'Karnataka Express', 'Express', '1111111', FALSE, 85.00),
(12028, 'SBC-MAS Shatabdi Express', 'Shatabdi', '1111111', TRUE, 110.00),
(22691, 'Bengaluru Rajdhani Express', 'Rajdhani', '0101010', TRUE, 120.00);

-- Train Route Stops for Train 20607 (MAS-MYS Vande Bharat)
INSERT INTO train_route_stops (train_number, station_code, stop_sequence_number, arrival_time, departure_time, halt_minutes, distance_from_origin_km, day_of_journey, platform_number) VALUES
(20607, 'MAS', 1, '06:00:00', '06:00:00', 0, 0.00, 0, 1),
(20607, 'SBC', 2, '09:30:00', '09:40:00', 10, 335.00, 0, 5),
(20607, 'YPR', 3, '10:10:00', '10:15:00', 5, 355.00, 0, 3),
(20607, 'MYS', 4, '11:45:00', '11:45:00', 0, 485.00, 0, 2);

-- Train Route Stops for Train 12627 (Karnataka Express)
INSERT INTO train_route_stops (train_number, station_code, stop_sequence_number, arrival_time, departure_time, halt_minutes, distance_from_origin_km, day_of_journey, platform_number) VALUES
(12627, 'BCT', 1, '20:00:00', '20:00:00', 0, 0.00, 0, 8),
(12627, 'NDLS', 2, '14:30:00', '14:50:00', 20, 1384.00, 1, 12),
(12627, 'YPR', 3, '19:30:00', '19:40:00', 10, 2380.00, 2, 4),
(12627, 'SBC', 4, '20:00:00', '20:00:00', 0, 2400.00, 2, 7);

-- Train Route Stops for Train 12028 (SBC-MAS Shatabdi)
INSERT INTO train_route_stops (train_number, station_code, stop_sequence_number, arrival_time, departure_time, halt_minutes, distance_from_origin_km, day_of_journey, platform_number) VALUES
(12028, 'SBC', 1, '06:30:00', '06:30:00', 0, 0.00, 0, 6),
(12028, 'YPR', 2, '06:50:00', '06:55:00', 5, 20.00, 0, 2),
(12028, 'MAS', 3, '11:45:00', '11:45:00', 0, 355.00, 0, 8);

-- Train Route Stops for Train 22691 (Bengaluru Rajdhani)
INSERT INTO train_route_stops (train_number, station_code, stop_sequence_number, arrival_time, departure_time, halt_minutes, distance_from_origin_km, day_of_journey, platform_number) VALUES
(22691, 'SBC', 1, '20:15:00', '20:15:00', 0, 0.00, 0, 1),
(22691, 'NDLS', 2, '06:35:00', '06:35:00', 0, 2444.00, 1, 16);

-- Fare Rules
INSERT INTO fare_rules (train_type, class_code, base_rate_per_km, reservation_charge, superfast_surcharge, tatkal_surcharge_pct, gst_pct) VALUES
('Vande_Bharat', 'CC', 1.75, 40.00, 75.00, 30.00, 5.00),
('Vande_Bharat', 'EC', 2.50, 50.00, 75.00, 30.00, 5.00),
('Rajdhani', '1A', 2.00, 50.00, 75.00, 30.00, 5.00),
('Rajdhani', '2A', 1.40, 40.00, 75.00, 30.00, 5.00),
('Rajdhani', '3A', 1.00, 40.00, 75.00, 30.00, 5.00),
('Shatabdi', 'CC', 1.50, 40.00, 45.00, 30.00, 5.00),
('Shatabdi', 'EC', 2.00, 50.00, 45.00, 30.00, 5.00),
('Express', '2A', 1.00, 35.00, 30.00, 10.00, 5.00),
('Express', '3A', 0.75, 35.00, 30.00, 10.00, 5.00),
('Express', 'SL', 0.50, 20.00, 30.00, 10.00, 0.00),
('Superfast', '2A', 1.10, 35.00, 45.00, 15.00, 5.00),
('Superfast', '3A', 0.80, 35.00, 45.00, 15.00, 5.00),
('Superfast', 'SL', 0.55, 20.00, 45.00, 15.00, 0.00);

-- Train Coaches for Train 20607 (Vande Bharat - All Chair Car)
INSERT INTO train_coaches (train_number, coach_position, coach_designator, class_code, total_berths) VALUES
(20607, 1, 'EC1', 'EC', 56),
(20607, 2, 'C1', 'CC', 78),
(20607, 3, 'C2', 'CC', 78),
(20607, 4, 'C3', 'CC', 78),
(20607, 5, 'C4', 'CC', 78),
(20607, 6, 'C5', 'CC', 78);

-- Train Coaches for Train 12028 (Shatabdi)
INSERT INTO train_coaches (train_number, coach_position, coach_designator, class_code, total_berths) VALUES
(12028, 1, 'EC1', 'EC', 52),
(12028, 2, 'C1', 'CC', 72),
(12028, 3, 'C2', 'CC', 72),
(12028, 4, 'C3', 'CC', 72);

-- Train Coaches for Train 22691 (Rajdhani - Sleeper classes)
INSERT INTO train_coaches (train_number, coach_position, coach_designator, class_code, total_berths) VALUES
(22691, 1, 'A1', '1A', 18),
(22691, 2, 'A2', '1A', 18),
(22691, 3, 'B1', '2A', 46),
(22691, 4, 'B2', '2A', 46),
(22691, 5, 'B3', '2A', 46),
(22691, 6, 'A1', '3A', 64),
(22691, 7, 'A2', '3A', 64);

-- Train Coaches for Train 12627 (Karnataka Express)
INSERT INTO train_coaches (train_number, coach_position, coach_designator, class_code, total_berths) VALUES
(12627, 1, 'B1', '2A', 46),
(12627, 2, 'B2', '2A', 46),
(12627, 3, 'A1', '3A', 64),
(12627, 4, 'A2', '3A', 64),
(12627, 5, 'S1', 'SL', 72),
(12627, 6, 'S2', 'SL', 72),
(12627, 7, 'S3', 'SL', 72);

