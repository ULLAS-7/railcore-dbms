-- ========================================
-- RailCore: Railway Management Database System
-- Complete SQL Implementation (PostgreSQL/MySQL Compatible)
-- ========================================

-- ========================================
-- PART 1: DROP EXISTING OBJECTS (Clean Start)
-- ========================================

DROP TABLE IF EXISTS waitlist_promotion_audit_log CASCADE;
DROP TABLE IF EXISTS payment_transactions CASCADE;
DROP TABLE IF EXISTS berth_segment_locks CASCADE;
DROP TABLE IF EXISTS ticket_passengers CASCADE;
DROP TABLE IF EXISTS pnr_bookings CASCADE;
DROP TABLE IF EXISTS berths_inventory CASCADE;
DROP TABLE IF EXISTS train_coaches CASCADE;
DROP TABLE IF EXISTS train_route_stops CASCADE;
DROP TABLE IF EXISTS fare_rules CASCADE;
DROP TABLE IF EXISTS passengers_users CASCADE;
DROP TABLE IF EXISTS trains CASCADE;
DROP TABLE IF EXISTS stations CASCADE;

DROP FUNCTION IF EXISTS fn_calculate_dynamic_fare CASCADE;
DROP PROCEDURE IF EXISTS sp_book_ticket_with_acid CASCADE;
DROP TRIGGER IF EXISTS trg_auto_promote_on_cancellation ON ticket_passengers CASCADE;
DROP PROCEDURE IF EXISTS sp_prepare_reservation_chart CASCADE;

DROP VIEW IF EXISTS vw_live_seat_availability_matrix CASCADE;
DROP VIEW IF EXISTS vw_pnr_complete_status CASCADE;
DROP VIEW IF EXISTS vw_station_digital_display_board CASCADE;
DROP VIEW IF EXISTS vw_railway_revenue_analytics CASCADE;

-- ========================================
-- PART 2: CREATE TABLES (BCNF Normalized Schema)
-- ========================================

-- Table 1: Stations
CREATE TABLE stations (
    station_code VARCHAR(10) PRIMARY KEY,
    station_name VARCHAR(200) NOT NULL,
    railway_zone VARCHAR(50) NOT NULL,
    city VARCHAR(100) NOT NULL,
    state VARCHAR(100) NOT NULL,
    num_platforms INTEGER NOT NULL CHECK (num_platforms > 0),
    latitude DECIMAL(9,6) NOT NULL CHECK (latitude BETWEEN -90 AND 90),
    longitude DECIMAL(9,6) NOT NULL CHECK (longitude BETWEEN -180 AND 180)
);

CREATE INDEX idx_stations_city ON stations(city);
CREATE INDEX idx_stations_state ON stations(state);

-- Table 2: Trains
CREATE TABLE trains (
    train_number INTEGER PRIMARY KEY,
    train_name VARCHAR(200) NOT NULL,
    train_type VARCHAR(20) NOT NULL CHECK (train_type IN ('Vande_Bharat', 'Rajdhani', 'Shatabdi', 'Superfast', 'Express')),
    running_days_bitmask CHAR(7) NOT NULL CHECK (LENGTH(running_days_bitmask) = 7),
    is_dynamic_fare_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    base_speed_kmph DECIMAL(5,2) NOT NULL CHECK (base_speed_kmph > 0)
);

CREATE INDEX idx_trains_type ON trains(train_type);

-- Table 3: Train Route Stops
CREATE TABLE train_route_stops (
    route_stop_id SERIAL PRIMARY KEY,
    train_number INTEGER NOT NULL,
    station_code VARCHAR(10) NOT NULL,
    stop_sequence_number INTEGER NOT NULL CHECK (stop_sequence_number > 0),
    arrival_time TIME,
    departure_time TIME NOT NULL,
    halt_minutes INTEGER NOT NULL DEFAULT 0 CHECK (halt_minutes >= 0),
    distance_from_origin_km DECIMAL(8,2) NOT NULL CHECK (distance_from_origin_km >= 0),
    day_of_journey INTEGER NOT NULL DEFAULT 0 CHECK (day_of_journey >= 0),
    platform_number INTEGER CHECK (platform_number > 0),
    FOREIGN KEY (train_number) REFERENCES trains(train_number) ON DELETE CASCADE,
    FOREIGN KEY (station_code) REFERENCES stations(station_code) ON DELETE RESTRICT,
    UNIQUE (train_number, stop_sequence_number)
);

CREATE INDEX idx_route_train_seq ON train_route_stops(train_number, stop_sequence_number);
CREATE INDEX idx_route_station_time ON train_route_stops(station_code, departure_time);

-- Table 4: Train Coaches
CREATE TABLE train_coaches (
    coach_id SERIAL PRIMARY KEY,
    train_number INTEGER NOT NULL,
    coach_position INTEGER NOT NULL CHECK (coach_position > 0),
    coach_designator VARCHAR(10) NOT NULL,
    class_code VARCHAR(5) NOT NULL CHECK (class_code IN ('1A', '2A', '3A', 'SL', 'CC', 'EC')),
    total_berths INTEGER NOT NULL CHECK (total_berths > 0),
    FOREIGN KEY (train_number) REFERENCES trains(train_number) ON DELETE CASCADE
);

CREATE INDEX idx_coaches_train_class ON train_coaches(train_number, class_code);

-- Table 5: Berths Inventory
CREATE TABLE berths_inventory (
    berth_id SERIAL PRIMARY KEY,
    coach_id INTEGER NOT NULL,
    berth_number VARCHAR(10) NOT NULL,
    berth_type VARCHAR(5) NOT NULL CHECK (berth_type IN ('LB', 'MB', 'UB', 'SL', 'SU', 'WS', 'MS', 'AS')),
    is_senior_citizen_quota BOOLEAN NOT NULL DEFAULT FALSE,
    is_ladies_quota BOOLEAN NOT NULL DEFAULT FALSE,
    FOREIGN KEY (coach_id) REFERENCES train_coaches(coach_id) ON DELETE CASCADE
);

CREATE INDEX idx_berths_coach ON berths_inventory(coach_id);
CREATE INDEX idx_berths_type ON berths_inventory(berth_type);

-- Table 6: Passengers/Users
CREATE TABLE passengers_users (
    user_id SERIAL PRIMARY KEY,
    full_name VARCHAR(200) NOT NULL,
    email VARCHAR(200) NOT NULL UNIQUE,
    phone VARCHAR(15) NOT NULL UNIQUE,
    dob DATE NOT NULL CHECK (dob < CURRENT_DATE),
    gender VARCHAR(10) NOT NULL CHECK (gender IN ('Male', 'Female', 'Other')),
    kyc_verified BOOLEAN NOT NULL DEFAULT FALSE,
    concession_type VARCHAR(20) NOT NULL DEFAULT 'None' CHECK (concession_type IN ('None', 'Senior_Citizen', 'Student', 'Divyangjan', 'Defense')),
    created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE INDEX idx_users_email ON passengers_users(email);
CREATE INDEX idx_users_phone ON passengers_users(phone);

-- Table 7: Fare Rules
CREATE TABLE fare_rules (
    rule_id SERIAL PRIMARY KEY,
    train_type VARCHAR(20) NOT NULL,
    class_code VARCHAR(5) NOT NULL,
    base_rate_per_km DECIMAL(10,2) NOT NULL CHECK (base_rate_per_km > 0),
    reservation_charge DECIMAL(10,2) NOT NULL DEFAULT 0,
    superfast_surcharge DECIMAL(10,2) NOT NULL DEFAULT 0,
    tatkal_surcharge_pct DECIMAL(5,2) NOT NULL DEFAULT 0,
    gst_pct DECIMAL(5,2) NOT NULL DEFAULT 0,
    UNIQUE (train_type, class_code)
);

-- Table 8: PNR Bookings
CREATE TABLE pnr_bookings (
    pnr_number CHAR(10) PRIMARY KEY,
    user_id INTEGER NOT NULL,
    train_number INTEGER NOT NULL,
    journey_date DATE NOT NULL CHECK (journey_date >= CURRENT_DATE),
    boarding_station VARCHAR(10) NOT NULL,
    destination_station VARCHAR(10) NOT NULL,
    from_stop_seq INTEGER NOT NULL,
    to_stop_seq INTEGER NOT NULL,
    class_code VARCHAR(5) NOT NULL,
    quota_type VARCHAR(5) NOT NULL CHECK (quota_type IN ('GN', 'TQ', 'LD', 'SS')),
    booking_timestamp TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    overall_status VARCHAR(20) NOT NULL CHECK (overall_status IN ('CONFIRMED', 'PARTIAL', 'WAITLISTED', 'CANCELLED')),
    total_fare_paid DECIMAL(10,2) NOT NULL CHECK (total_fare_paid >= 0),
    chart_prepared BOOLEAN NOT NULL DEFAULT FALSE,
    FOREIGN KEY (user_id) REFERENCES passengers_users(user_id) ON DELETE RESTRICT,
    FOREIGN KEY (train_number) REFERENCES trains(train_number) ON DELETE RESTRICT,
    FOREIGN KEY (boarding_station) REFERENCES stations(station_code) ON DELETE RESTRICT,
    FOREIGN KEY (destination_station) REFERENCES stations(station_code) ON DELETE RESTRICT,
    CHECK (from_stop_seq < to_stop_seq)
);

CREATE INDEX idx_pnr_user ON pnr_bookings(user_id);
CREATE INDEX idx_pnr_train_date_class ON pnr_bookings(train_number, journey_date, class_code);

-- Table 9: Ticket Passengers
CREATE TABLE ticket_passengers (
    ticket_passenger_id SERIAL PRIMARY KEY,
    pnr_number CHAR(10) NOT NULL,
    passenger_name VARCHAR(200) NOT NULL,
    age INTEGER NOT NULL CHECK (age > 0 AND age < 120),
    gender VARCHAR(10) NOT NULL CHECK (gender IN ('Male', 'Female', 'Other')),
    berth_preference VARCHAR(5),
    booking_status VARCHAR(5) NOT NULL CHECK (booking_status IN ('CNF', 'RAC', 'WL')),
    current_status VARCHAR(5) NOT NULL CHECK (current_status IN ('CNF', 'RAC', 'WL', 'CAN')),
    allocated_coach VARCHAR(10),
    allocated_berth_number VARCHAR(10),
    allocated_berth_type VARCHAR(5),
    rac_or_wl_number INTEGER,
    fare_component DECIMAL(10,2) NOT NULL CHECK (fare_component >= 0),
    FOREIGN KEY (pnr_number) REFERENCES pnr_bookings(pnr_number) ON DELETE CASCADE
);

CREATE INDEX idx_ticket_pnr_status ON ticket_passengers(pnr_number, current_status);
CREATE INDEX idx_ticket_promotion_queue ON ticket_passengers(pnr_number, current_status, rac_or_wl_number);

-- Table 10: Berth Segment Locks (Critical for multi-leg reuse!)
CREATE TABLE berth_segment_locks (
    lock_id SERIAL PRIMARY KEY,
    train_number INTEGER NOT NULL,
    journey_date DATE NOT NULL,
    berth_id INTEGER NOT NULL,
    from_stop_seq INTEGER NOT NULL,
    to_stop_seq INTEGER NOT NULL,
    ticket_passenger_id INTEGER NOT NULL,
    lock_status VARCHAR(10) NOT NULL CHECK (lock_status IN ('BOOKED', 'RELEASED')),
    FOREIGN KEY (train_number) REFERENCES trains(train_number) ON DELETE CASCADE,
    FOREIGN KEY (berth_id) REFERENCES berths_inventory(berth_id) ON DELETE RESTRICT,
    FOREIGN KEY (ticket_passenger_id) REFERENCES ticket_passengers(ticket_passenger_id) ON DELETE CASCADE,
    CHECK (from_stop_seq < to_stop_seq)
);

CREATE INDEX idx_locks_train_date_berth ON berth_segment_locks(train_number, journey_date, berth_id, from_stop_seq, to_stop_seq);
CREATE INDEX idx_locks_status_date ON berth_segment_locks(lock_status, journey_date);

-- Table 11: Payment Transactions
CREATE TABLE payment_transactions (
    txn_id SERIAL PRIMARY KEY,
    pnr_number CHAR(10) NOT NULL,
    payment_gateway_ref VARCHAR(100),
    payment_method VARCHAR(20) NOT NULL CHECK (payment_method IN ('UPI', 'Credit_Card', 'NetBanking', 'IRCTC_Wallet')),
    amount_charged DECIMAL(10,2) NOT NULL CHECK (amount_charged > 0),
    refund_amount DECIMAL(10,2) DEFAULT 0,
    payment_status VARCHAR(20) NOT NULL CHECK (payment_status IN ('SUCCESS', 'FAILED', 'REFUNDED', 'PARTIAL_REFUND')),
    txn_timestamp TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (pnr_number) REFERENCES pnr_bookings(pnr_number) ON DELETE CASCADE
);

CREATE INDEX idx_payment_pnr ON payment_transactions(pnr_number);
CREATE INDEX idx_payment_status ON payment_transactions(payment_status);

-- Table 12: Waitlist Promotion Audit Log
CREATE TABLE waitlist_promotion_audit_log (
    audit_id SERIAL PRIMARY KEY,
    event_timestamp TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
    train_number INTEGER NOT NULL,
    journey_date DATE NOT NULL,
    cancelled_pnr CHAR(10),
    cancelled_passenger_id INTEGER,
    freed_coach VARCHAR(10),
    freed_berth_number VARCHAR(10),
    promoted_pnr CHAR(10),
    promoted_passenger_id INTEGER,
    previous_status VARCHAR(5),
    new_status VARCHAR(5),
    refund_processed BOOLEAN NOT NULL DEFAULT FALSE
);

CREATE INDEX idx_audit_timestamp ON waitlist_promotion_audit_log(event_timestamp);
CREATE INDEX idx_audit_train_date ON waitlist_promotion_audit_log(train_number, journey_date);

