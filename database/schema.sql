-- ============================================================================
-- RailCore 3.0: Authoritative Relational Database Schema (SQLite 3.35+ / ANSI)
-- 13 Normalized Entities with Strict Constraints & Segment-Leg Uniqueness
-- ============================================================================

PRAGMA foreign_keys = ON;

-- 1. Users & Authentication
CREATE TABLE IF NOT EXISTS users (
    user_id INTEGER PRIMARY KEY AUTOINCREMENT,
    full_name TEXT NOT NULL CHECK (length(trim(full_name)) >= 2),
    email TEXT NOT NULL UNIQUE,
    password_hash TEXT NOT NULL,
    role TEXT NOT NULL DEFAULT 'PASSENGER' CHECK (role IN ('PASSENGER', 'TEACHER_ADMIN')),
    auth_provider TEXT NOT NULL DEFAULT 'LOCAL' CHECK (auth_provider IN ('LOCAL', 'GOOGLE_OAUTH')),
    phone TEXT NOT NULL UNIQUE,
    dob TEXT NOT NULL,
    gender TEXT NOT NULL CHECK (gender IN ('Male', 'Female', 'Other')),
    kyc_verified INTEGER NOT NULL DEFAULT 0 CHECK (kyc_verified IN (0, 1)),
    concession_type TEXT NOT NULL DEFAULT 'None' CHECK (concession_type IN ('None', 'Senior_Citizen', 'Student', 'Divyangjan', 'Defense')),
    created_at TEXT NOT NULL DEFAULT (datetime('now'))
);

-- 2. Stations
CREATE TABLE IF NOT EXISTS stations (
    station_code TEXT PRIMARY KEY CHECK (length(station_code) BETWEEN 2 AND 10),
    station_name TEXT NOT NULL,
    railway_zone TEXT NOT NULL,
    city TEXT NOT NULL,
    state TEXT NOT NULL,
    num_platforms INTEGER NOT NULL CHECK (num_platforms > 0),
    latitude REAL NOT NULL CHECK (latitude BETWEEN -90 AND 90),
    longitude REAL NOT NULL CHECK (longitude BETWEEN -180 AND 180)
);

-- 3. Trains (Recurring Service Definition)
CREATE TABLE IF NOT EXISTS trains (
    train_number INTEGER PRIMARY KEY CHECK (train_number BETWEEN 10000 AND 99999),
    train_name TEXT NOT NULL,
    train_type TEXT NOT NULL CHECK (train_type IN ('Vande_Bharat', 'Rajdhani', 'Shatabdi', 'Superfast', 'Express')),
    running_days_bitmask TEXT NOT NULL CHECK (length(running_days_bitmask) = 7),
    is_dynamic_fare_enabled INTEGER NOT NULL DEFAULT 0 CHECK (is_dynamic_fare_enabled IN (0, 1)),
    base_speed_kmph REAL NOT NULL CHECK (base_speed_kmph > 0)
);

-- 4. Train Route Stops (Ordered Stops along a Train's Route)
CREATE TABLE IF NOT EXISTS train_route_stops (
    route_stop_id INTEGER PRIMARY KEY AUTOINCREMENT,
    train_number INTEGER NOT NULL REFERENCES trains(train_number) ON DELETE CASCADE,
    station_code TEXT NOT NULL REFERENCES stations(station_code) ON DELETE RESTRICT,
    stop_sequence_number INTEGER NOT NULL CHECK (stop_sequence_number > 0),
    arrival_time TEXT,
    departure_time TEXT,
    halt_minutes INTEGER NOT NULL DEFAULT 0 CHECK (halt_minutes >= 0),
    distance_from_origin_km REAL NOT NULL CHECK (distance_from_origin_km >= 0),
    day_offset INTEGER NOT NULL DEFAULT 0 CHECK (day_offset >= 0),
    platform_number INTEGER NOT NULL CHECK (platform_number > 0),
    UNIQUE (train_number, stop_sequence_number),
    UNIQUE (train_number, station_code)
);

-- 5. Train Runs (Individual Scheduled Journey on a Specific Date)
CREATE TABLE IF NOT EXISTS train_runs (
    run_id INTEGER PRIMARY KEY AUTOINCREMENT,
    train_number INTEGER NOT NULL REFERENCES trains(train_number) ON DELETE CASCADE,
    journey_date TEXT NOT NULL CHECK (journey_date LIKE '____-__-__'),
    run_status TEXT NOT NULL DEFAULT 'SCHEDULED' CHECK (run_status IN ('SCHEDULED', 'CHART_PREPARED', 'DEPARTED', 'CANCELLED')),
    rac_limit_per_class INTEGER NOT NULL DEFAULT 4 CHECK (rac_limit_per_class >= 0),
    wl_limit_per_class INTEGER NOT NULL DEFAULT 10 CHECK (wl_limit_per_class >= 0),
    UNIQUE (train_number, journey_date)
);

-- 6. Coaches (Physical Marshalling of a Train)
CREATE TABLE IF NOT EXISTS coaches (
    coach_id INTEGER PRIMARY KEY AUTOINCREMENT,
    train_number INTEGER NOT NULL REFERENCES trains(train_number) ON DELETE CASCADE,
    coach_position INTEGER NOT NULL CHECK (coach_position > 0),
    coach_designator TEXT NOT NULL,
    class_code TEXT NOT NULL CHECK (class_code IN ('1A', '2A', '3A', 'SL', 'CC', 'EC')),
    total_berths INTEGER NOT NULL CHECK (total_berths > 0),
    UNIQUE (train_number, coach_designator),
    UNIQUE (train_number, coach_position)
);

-- 7. Berths (Individual Physical Seats/Berths in a Coach)
CREATE TABLE IF NOT EXISTS berths (
    berth_id INTEGER PRIMARY KEY AUTOINCREMENT,
    coach_id INTEGER NOT NULL REFERENCES coaches(coach_id) ON DELETE CASCADE,
    berth_number INTEGER NOT NULL CHECK (berth_number > 0),
    berth_type TEXT NOT NULL CHECK (berth_type IN ('LB', 'MB', 'UB', 'SL', 'SU', 'WS', 'MS', 'AS')),
    is_senior_quota INTEGER NOT NULL DEFAULT 0 CHECK (is_senior_quota IN (0, 1)),
    is_ladies_quota INTEGER NOT NULL DEFAULT 0 CHECK (is_ladies_quota IN (0, 1)),
    UNIQUE (coach_id, berth_number)
);

-- 8. Fare Rules (Monetary Values in Integer Paise for Exact Arithmetic)
CREATE TABLE IF NOT EXISTS fare_rules (
    rule_id INTEGER PRIMARY KEY AUTOINCREMENT,
    train_type TEXT NOT NULL CHECK (train_type IN ('Vande_Bharat', 'Rajdhani', 'Shatabdi', 'Superfast', 'Express')),
    class_code TEXT NOT NULL CHECK (class_code IN ('1A', '2A', '3A', 'SL', 'CC', 'EC')),
    base_rate_paise_per_km INTEGER NOT NULL CHECK (base_rate_paise_per_km > 0),
    reservation_charge_paise INTEGER NOT NULL DEFAULT 4000 CHECK (reservation_charge_paise >= 0),
    superfast_surcharge_paise INTEGER NOT NULL DEFAULT 4500 CHECK (superfast_surcharge_paise >= 0),
    tatkal_surcharge_pct INTEGER NOT NULL DEFAULT 30 CHECK (tatkal_surcharge_pct BETWEEN 0 AND 100),
    gst_pct INTEGER NOT NULL DEFAULT 5 CHECK (gst_pct BETWEEN 0 AND 28),
    UNIQUE (train_type, class_code)
);

-- 9. Bookings (PNR Header)
CREATE TABLE IF NOT EXISTS bookings (
    pnr_number TEXT PRIMARY KEY CHECK (length(pnr_number) = 10),
    user_id INTEGER NOT NULL REFERENCES users(user_id) ON DELETE RESTRICT,
    run_id INTEGER NOT NULL REFERENCES train_runs(run_id) ON DELETE RESTRICT,
    boarding_station TEXT NOT NULL REFERENCES stations(station_code) ON DELETE RESTRICT,
    destination_station TEXT NOT NULL REFERENCES stations(station_code) ON DELETE RESTRICT,
    from_stop_seq INTEGER NOT NULL CHECK (from_stop_seq > 0),
    to_stop_seq INTEGER NOT NULL CHECK (to_stop_seq > from_stop_seq),
    class_code TEXT NOT NULL CHECK (class_code IN ('1A', '2A', '3A', 'SL', 'CC', 'EC')),
    quota_type TEXT NOT NULL DEFAULT 'GN' CHECK (quota_type IN ('GN', 'TQ', 'LD', 'SS')),
    booking_timestamp TEXT NOT NULL DEFAULT (datetime('now')),
    overall_status TEXT NOT NULL DEFAULT 'CONFIRMED' CHECK (overall_status IN ('CONFIRMED', 'PARTIAL', 'WAITLISTED', 'CANCELLED')),
    total_fare_paise INTEGER NOT NULL CHECK (total_fare_paise >= 0),
    idempotency_key TEXT UNIQUE
);

-- 10. Booking Passengers (Individual Travelers under a PNR)
CREATE TABLE IF NOT EXISTS booking_passengers (
    passenger_id INTEGER PRIMARY KEY AUTOINCREMENT,
    pnr_number TEXT NOT NULL REFERENCES bookings(pnr_number) ON DELETE CASCADE,
    passenger_name TEXT NOT NULL CHECK (length(trim(passenger_name)) >= 2),
    age INTEGER NOT NULL CHECK (age BETWEEN 1 AND 125),
    gender TEXT NOT NULL CHECK (gender IN ('Male', 'Female', 'Other')),
    berth_preference TEXT NOT NULL DEFAULT 'None' CHECK (berth_preference IN ('LB', 'MB', 'UB', 'SL', 'SU', 'WS', 'MS', 'AS', 'None')),
    booking_status TEXT NOT NULL CHECK (booking_status IN ('CNF', 'RAC', 'WL')),
    current_status TEXT NOT NULL CHECK (current_status IN ('CNF', 'RAC', 'WL', 'CAN')),
    allocated_berth_id INTEGER REFERENCES berths(berth_id) ON DELETE SET NULL,
    rac_or_wl_number INTEGER CHECK (rac_or_wl_number IS NULL OR rac_or_wl_number > 0),
    fare_paise INTEGER NOT NULL CHECK (fare_paise >= 0)
);

-- 11. Seat Allocations (Segment-Level Route-Leg Locks)
-- A journey from stop A to stop B locks legs [A, A+1, ..., B-1].
-- Partial unique index uq_active_seat_leg guarantees no two BOOKED passengers
-- can ever hold the same berth on the same train run for overlapping legs.
CREATE TABLE IF NOT EXISTS seat_allocations (
    allocation_id INTEGER PRIMARY KEY AUTOINCREMENT,
    run_id INTEGER NOT NULL REFERENCES train_runs(run_id) ON DELETE CASCADE,
    berth_id INTEGER NOT NULL REFERENCES berths(berth_id) ON DELETE CASCADE,
    leg_seq INTEGER NOT NULL CHECK (leg_seq > 0),
    passenger_id INTEGER NOT NULL REFERENCES booking_passengers(passenger_id) ON DELETE CASCADE,
    status TEXT NOT NULL DEFAULT 'BOOKED' CHECK (status IN ('BOOKED', 'RELEASED'))
);

-- 12. Payments (Simulated Payment & Refund Ledger in Integer Paise)
CREATE TABLE IF NOT EXISTS payments (
    payment_id INTEGER PRIMARY KEY AUTOINCREMENT,
    pnr_number TEXT NOT NULL REFERENCES bookings(pnr_number) ON DELETE CASCADE,
    gateway_ref TEXT NOT NULL UNIQUE,
    payment_method TEXT NOT NULL CHECK (payment_method IN ('UPI', 'Credit_Card', 'NetBanking', 'RailCore_Wallet')),
    amount_paise INTEGER NOT NULL CHECK (amount_paise >= 0),
    refund_paise INTEGER NOT NULL DEFAULT 0 CHECK (refund_paise >= 0),
    payment_status TEXT NOT NULL CHECK (payment_status IN ('SUCCESS', 'FAILED', 'REFUNDED', 'PARTIAL_REFUND')),
    txn_timestamp TEXT NOT NULL DEFAULT (datetime('now'))
);

-- 13. Promotion Audit Logs (Immutable Trigger & Workflow Audit Trail)
CREATE TABLE IF NOT EXISTS promotion_audit_logs (
    audit_id INTEGER PRIMARY KEY AUTOINCREMENT,
    event_timestamp TEXT NOT NULL DEFAULT (datetime('now')),
    run_id INTEGER NOT NULL REFERENCES train_runs(run_id) ON DELETE CASCADE,
    cancelled_pnr TEXT NOT NULL,
    cancelled_passenger_id INTEGER NOT NULL,
    freed_berth_id INTEGER,
    promoted_pnr TEXT,
    promoted_passenger_id INTEGER,
    previous_status TEXT NOT NULL,
    new_status TEXT NOT NULL,
    refund_paise INTEGER NOT NULL DEFAULT 0,
    notes TEXT
);
