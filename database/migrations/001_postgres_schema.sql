-- ============================================================================
-- RailCore 3.0: PostgreSQL 14+ Production Migration
-- Uses NUMERIC(10,2), Partial Unique Index on route legs, PL/pgSQL Procedures & Triggers
-- ============================================================================

CREATE TABLE IF NOT EXISTS users (
    user_id SERIAL PRIMARY KEY,
    full_name VARCHAR(200) NOT NULL,
    email VARCHAR(200) NOT NULL UNIQUE,
    password_hash TEXT NOT NULL,
    role VARCHAR(20) NOT NULL DEFAULT 'PASSENGER' CHECK (role IN ('PASSENGER', 'TEACHER_ADMIN')),
    auth_provider VARCHAR(20) NOT NULL DEFAULT 'LOCAL' CHECK (auth_provider IN ('LOCAL', 'GOOGLE_OAUTH')),
    phone VARCHAR(20) NOT NULL UNIQUE,
    dob DATE NOT NULL,
    gender VARCHAR(10) NOT NULL CHECK (gender IN ('Male', 'Female', 'Other')),
    kyc_verified BOOLEAN NOT NULL DEFAULT FALSE,
    concession_type VARCHAR(20) NOT NULL DEFAULT 'None',
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS stations (
    station_code VARCHAR(10) PRIMARY KEY,
    station_name VARCHAR(200) NOT NULL,
    railway_zone VARCHAR(50) NOT NULL,
    city VARCHAR(100) NOT NULL,
    state VARCHAR(100) NOT NULL,
    num_platforms INTEGER NOT NULL CHECK (num_platforms > 0),
    latitude NUMERIC(9,6) NOT NULL CHECK (latitude BETWEEN -90 AND 90),
    longitude NUMERIC(9,6) NOT NULL CHECK (longitude BETWEEN -180 AND 180)
);

CREATE TABLE IF NOT EXISTS trains (
    train_number INTEGER PRIMARY KEY CHECK (train_number BETWEEN 10000 AND 99999),
    train_name VARCHAR(200) NOT NULL,
    train_type VARCHAR(20) NOT NULL CHECK (train_type IN ('Vande_Bharat', 'Rajdhani', 'Shatabdi', 'Superfast', 'Express')),
    running_days_bitmask CHAR(7) NOT NULL CHECK (LENGTH(running_days_bitmask) = 7),
    is_dynamic_fare_enabled BOOLEAN NOT NULL DEFAULT FALSE,
    base_speed_kmph NUMERIC(5,2) NOT NULL CHECK (base_speed_kmph > 0)
);

CREATE TABLE IF NOT EXISTS train_route_stops (
    route_stop_id SERIAL PRIMARY KEY,
    train_number INTEGER NOT NULL REFERENCES trains(train_number) ON DELETE CASCADE,
    station_code VARCHAR(10) NOT NULL REFERENCES stations(station_code) ON DELETE RESTRICT,
    stop_sequence_number INTEGER NOT NULL CHECK (stop_sequence_number > 0),
    arrival_time TIME,
    departure_time TIME,
    halt_minutes INTEGER NOT NULL DEFAULT 0 CHECK (halt_minutes >= 0),
    distance_from_origin_km NUMERIC(8,2) NOT NULL CHECK (distance_from_origin_km >= 0),
    day_offset INTEGER NOT NULL DEFAULT 0 CHECK (day_offset >= 0),
    platform_number INTEGER NOT NULL CHECK (platform_number > 0),
    UNIQUE (train_number, stop_sequence_number),
    UNIQUE (train_number, station_code)
);

CREATE TABLE IF NOT EXISTS train_runs (
    run_id SERIAL PRIMARY KEY,
    train_number INTEGER NOT NULL REFERENCES trains(train_number) ON DELETE CASCADE,
    journey_date DATE NOT NULL,
    run_status VARCHAR(20) NOT NULL DEFAULT 'SCHEDULED' CHECK (run_status IN ('SCHEDULED', 'CHART_PREPARED', 'DEPARTED', 'CANCELLED')),
    rac_limit_per_class INTEGER NOT NULL DEFAULT 4,
    wl_limit_per_class INTEGER NOT NULL DEFAULT 10,
    UNIQUE (train_number, journey_date)
);

CREATE TABLE IF NOT EXISTS coaches (
    coach_id SERIAL PRIMARY KEY,
    train_number INTEGER NOT NULL REFERENCES trains(train_number) ON DELETE CASCADE,
    coach_position INTEGER NOT NULL CHECK (coach_position > 0),
    coach_designator VARCHAR(10) NOT NULL,
    class_code VARCHAR(5) NOT NULL CHECK (class_code IN ('1A', '2A', '3A', 'SL', 'CC', 'EC')),
    total_berths INTEGER NOT NULL CHECK (total_berths > 0),
    UNIQUE (train_number, coach_designator),
    UNIQUE (train_number, coach_position)
);

CREATE TABLE IF NOT EXISTS berths (
    berth_id SERIAL PRIMARY KEY,
    coach_id INTEGER NOT NULL REFERENCES coaches(coach_id) ON DELETE CASCADE,
    berth_number INTEGER NOT NULL CHECK (berth_number > 0),
    berth_type VARCHAR(5) NOT NULL CHECK (berth_type IN ('LB', 'MB', 'UB', 'SL', 'SU', 'WS', 'MS', 'AS')),
    is_senior_quota BOOLEAN NOT NULL DEFAULT FALSE,
    is_ladies_quota BOOLEAN NOT NULL DEFAULT FALSE,
    UNIQUE (coach_id, berth_number)
);

CREATE TABLE IF NOT EXISTS fare_rules (
    rule_id SERIAL PRIMARY KEY,
    train_type VARCHAR(20) NOT NULL,
    class_code VARCHAR(5) NOT NULL,
    base_rate_per_km NUMERIC(10,2) NOT NULL CHECK (base_rate_per_km > 0),
    reservation_charge NUMERIC(10,2) NOT NULL DEFAULT 40.00,
    superfast_surcharge NUMERIC(10,2) NOT NULL DEFAULT 45.00,
    tatkal_surcharge_pct NUMERIC(5,2) NOT NULL DEFAULT 30.00,
    gst_pct NUMERIC(5,2) NOT NULL DEFAULT 5.00,
    UNIQUE (train_type, class_code)
);

CREATE TABLE IF NOT EXISTS bookings (
    pnr_number CHAR(10) PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(user_id) ON DELETE RESTRICT,
    run_id INTEGER NOT NULL REFERENCES train_runs(run_id) ON DELETE RESTRICT,
    boarding_station VARCHAR(10) NOT NULL REFERENCES stations(station_code),
    destination_station VARCHAR(10) NOT NULL REFERENCES stations(station_code),
    from_stop_seq INTEGER NOT NULL CHECK (from_stop_seq > 0),
    to_stop_seq INTEGER NOT NULL CHECK (to_stop_seq > from_stop_seq),
    class_code VARCHAR(5) NOT NULL,
    quota_type VARCHAR(5) NOT NULL DEFAULT 'GN',
    booking_timestamp TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    overall_status VARCHAR(20) NOT NULL DEFAULT 'CONFIRMED',
    total_fare_inr NUMERIC(10,2) NOT NULL CHECK (total_fare_inr >= 0),
    idempotency_key VARCHAR(100) UNIQUE
);

CREATE TABLE IF NOT EXISTS booking_passengers (
    passenger_id SERIAL PRIMARY KEY,
    pnr_number CHAR(10) NOT NULL REFERENCES bookings(pnr_number) ON DELETE CASCADE,
    passenger_name VARCHAR(200) NOT NULL,
    age INTEGER NOT NULL CHECK (age BETWEEN 1 AND 125),
    gender VARCHAR(10) NOT NULL,
    berth_preference VARCHAR(5) NOT NULL DEFAULT 'None',
    booking_status VARCHAR(5) NOT NULL CHECK (booking_status IN ('CNF', 'RAC', 'WL')),
    current_status VARCHAR(5) NOT NULL CHECK (current_status IN ('CNF', 'RAC', 'WL', 'CAN')),
    allocated_berth_id INTEGER REFERENCES berths(berth_id),
    rac_or_wl_number INTEGER,
    fare_inr NUMERIC(10,2) NOT NULL CHECK (fare_inr >= 0)
);

CREATE TABLE IF NOT EXISTS seat_allocations (
    allocation_id SERIAL PRIMARY KEY,
    run_id INTEGER NOT NULL REFERENCES train_runs(run_id) ON DELETE CASCADE,
    berth_id INTEGER NOT NULL REFERENCES berths(berth_id) ON DELETE CASCADE,
    leg_seq INTEGER NOT NULL CHECK (leg_seq > 0),
    passenger_id INTEGER NOT NULL REFERENCES booking_passengers(passenger_id) ON DELETE CASCADE,
    status VARCHAR(15) NOT NULL DEFAULT 'BOOKED' CHECK (status IN ('BOOKED', 'RELEASED'))
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_active_seat_leg
    ON seat_allocations(run_id, berth_id, leg_seq)
    WHERE status = 'BOOKED';

CREATE TABLE IF NOT EXISTS payments (
    payment_id SERIAL PRIMARY KEY,
    pnr_number CHAR(10) NOT NULL REFERENCES bookings(pnr_number) ON DELETE CASCADE,
    gateway_ref VARCHAR(100) NOT NULL UNIQUE,
    payment_method VARCHAR(20) NOT NULL,
    amount_inr NUMERIC(10,2) NOT NULL CHECK (amount_inr >= 0),
    refund_inr NUMERIC(10,2) NOT NULL DEFAULT 0.00,
    payment_status VARCHAR(20) NOT NULL,
    txn_timestamp TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

CREATE TABLE IF NOT EXISTS promotion_audit_logs (
    audit_id SERIAL PRIMARY KEY,
    event_timestamp TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    run_id INTEGER NOT NULL REFERENCES train_runs(run_id) ON DELETE CASCADE,
    cancelled_pnr CHAR(10) NOT NULL,
    cancelled_passenger_id INTEGER NOT NULL,
    freed_berth_id INTEGER,
    promoted_pnr CHAR(10),
    promoted_passenger_id INTEGER,
    previous_status VARCHAR(10) NOT NULL,
    new_status VARCHAR(10) NOT NULL,
    refund_inr NUMERIC(10,2) NOT NULL DEFAULT 0.00,
    notes TEXT
);
