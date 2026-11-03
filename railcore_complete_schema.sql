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

-- ========================================
-- PART 3: ADVANCED FUNCTIONS
-- ========================================

-- Function: Dynamic Fare Calculation with Surge Pricing
CREATE OR REPLACE FUNCTION fn_calculate_dynamic_fare(
    p_train_number INTEGER,
    p_class_code VARCHAR(5),
    p_from_stop_seq INTEGER,
    p_to_stop_seq INTEGER,
    p_journey_date DATE,
    p_quota_type VARCHAR(5),
    p_passenger_age INTEGER
) RETURNS DECIMAL(10,2) AS 
DECLARE
    v_distance DECIMAL(10,2);
    v_base_rate DECIMAL(10,2);
    v_reservation_charge DECIMAL(10,2);
    v_superfast_surcharge DECIMAL(10,2);
    v_tatkal_surcharge_pct DECIMAL(5,2);
    v_gst_pct DECIMAL(5,2);
    v_train_type VARCHAR(20);
    v_is_dynamic_enabled BOOLEAN;
    v_base_fare DECIMAL(10,2);
    v_surge_multiplier DECIMAL(5,2) := 1.0;
    v_occupancy_pct DECIMAL(5,2);
    v_total_berths INTEGER;
    v_booked_berths INTEGER;
    v_final_fare DECIMAL(10,2);
    v_discount DECIMAL(10,2) := 0;
    v_tatkal_surcharge DECIMAL(10,2) := 0;
    v_gst_amount DECIMAL(10,2) := 0;
BEGIN
    -- Calculate distance between stops
    SELECT 
        (MAX(CASE WHEN stop_sequence_number = p_to_stop_seq THEN distance_from_origin_km END) -
         MAX(CASE WHEN stop_sequence_number = p_from_stop_seq THEN distance_from_origin_km END))
    INTO v_distance
    FROM train_route_stops
    WHERE train_number = p_train_number;
    
    -- Get train type and dynamic fare flag
    SELECT train_type, is_dynamic_fare_enabled
    INTO v_train_type, v_is_dynamic_enabled
    FROM trains
    WHERE train_number = p_train_number;
    
    -- Get fare rules
    SELECT base_rate_per_km, reservation_charge, superfast_surcharge, tatkal_surcharge_pct, gst_pct
    INTO v_base_rate, v_reservation_charge, v_superfast_surcharge, v_tatkal_surcharge_pct, v_gst_pct
    FROM fare_rules
    WHERE train_type = v_train_type AND class_code = p_class_code;
    
    -- Calculate base fare
    v_base_fare := v_distance * v_base_rate;
    
    -- Apply dynamic surge pricing if enabled
    IF v_is_dynamic_enabled THEN
        -- Calculate occupancy percentage for this train/date/class/segment
        SELECT COUNT(DISTINCT tc.coach_id) * tc_max.total_berths INTO v_total_berths
        FROM train_coaches tc
        CROSS JOIN (SELECT total_berths FROM train_coaches WHERE train_number = p_train_number AND class_code = p_class_code LIMIT 1) tc_max
        WHERE tc.train_number = p_train_number AND tc.class_code = p_class_code;
        
        SELECT COUNT(DISTINCT bsl.berth_id) INTO v_booked_berths
        FROM berth_segment_locks bsl
        JOIN berths_inventory bi ON bsl.berth_id = bi.berth_id
        JOIN train_coaches tc ON bi.coach_id = tc.coach_id
        WHERE bsl.train_number = p_train_number 
          AND bsl.journey_date = p_journey_date
          AND tc.class_code = p_class_code
          AND bsl.lock_status = 'BOOKED'
          AND NOT (bsl.to_stop_seq <= p_from_stop_seq OR bsl.from_stop_seq >= p_to_stop_seq);
        
        v_occupancy_pct := (v_booked_berths::DECIMAL / NULLIF(v_total_berths, 0)) * 100;
        
        -- Surge: +10% for every 10% booked, capped at 1.5x
        v_surge_multiplier := LEAST(1.5, 1.0 + (FLOOR(v_occupancy_pct / 10) * 0.1));
        v_base_fare := v_base_fare * v_surge_multiplier;
    END IF;
    
    -- Apply Tatkal surcharge
    IF p_quota_type = 'TQ' THEN
        v_tatkal_surcharge := v_base_fare * (v_tatkal_surcharge_pct / 100);
    END IF;
    
    -- Apply Senior Citizen discount (40%)
    IF p_passenger_age >= 60 THEN
        v_discount := v_base_fare * 0.40;
    END IF;
    
    -- Calculate GST for AC classes
    IF p_class_code IN ('1A', '2A', '3A', 'CC') THEN
        v_gst_amount := (v_base_fare + v_reservation_charge + v_superfast_surcharge + v_tatkal_surcharge - v_discount) * (v_gst_pct / 100);
    END IF;
    
    -- Final fare calculation
    v_final_fare := v_base_fare + v_reservation_charge + v_superfast_surcharge + v_tatkal_surcharge - v_discount + v_gst_amount;
    
    RETURN ROUND(v_final_fare, 2);
END;
 LANGUAGE plpgsql;

-- ========================================
-- PART 4: STORED PROCEDURES
-- ========================================

-- Procedure: Book Ticket with ACID Compliance
CREATE OR REPLACE PROCEDURE sp_book_ticket_with_acid(
    p_user_id INTEGER,
    p_train_number INTEGER,
    p_journey_date DATE,
    p_from_stop_seq INTEGER,
    p_to_stop_seq INTEGER,
    p_class_code VARCHAR(5),
    p_quota_type VARCHAR(5),
    p_passengers JSON,  -- Array of {name, age, gender, berth_preference}
    p_payment_method VARCHAR(20),
    OUT p_pnr_number CHAR(10),
    OUT p_status VARCHAR(50)
) AS 
DECLARE
    v_passenger JSON;
    v_available_berth_id INTEGER;
    v_allocated_coach VARCHAR(10);
    v_allocated_berth_number VARCHAR(10);
    v_allocated_berth_type VARCHAR(5);
    v_passenger_count INTEGER;
    v_confirmed_count INTEGER := 0;
    v_rac_count INTEGER;
    v_wl_count INTEGER;
    v_fare DECIMAL(10,2);
    v_total_fare DECIMAL(10,2) := 0;
    v_ticket_passenger_id INTEGER;
    v_overall_status VARCHAR(20);
    v_running_days_bitmask CHAR(7);
    v_day_of_week INTEGER;
BEGIN
    -- Start SERIALIZABLE transaction
    SET TRANSACTION ISOLATION LEVEL SERIALIZABLE;
    
    -- Validate running days
    SELECT running_days_bitmask INTO v_running_days_bitmask
    FROM trains WHERE train_number = p_train_number;
    
    v_day_of_week := EXTRACT(DOW FROM p_journey_date); -- 0=Sunday, 6=Saturday
    IF SUBSTRING(v_running_days_bitmask FROM v_day_of_week + 1 FOR 1) = '0' THEN
        RAISE EXCEPTION 'Train does not operate on this day';
    END IF;
    
    -- Check if chart already prepared
    IF EXISTS (
        SELECT 1 FROM pnr_bookings 
        WHERE train_number = p_train_number 
          AND journey_date = p_journey_date 
          AND chart_prepared = TRUE
    ) THEN
        RAISE EXCEPTION 'Chart already prepared for this train and date';
    END IF;
    
    -- Generate unique 10-digit PNR
    p_pnr_number := LPAD(FLOOR(RANDOM() * 10000000000)::TEXT, 10, '0');
    
    -- Get passenger count
    v_passenger_count := json_array_length(p_passengers);
    
    -- Get current RAC and WL counts
    SELECT 
        COALESCE(MAX(rac_or_wl_number), 0)
    INTO v_rac_count
    FROM ticket_passengers tp
    JOIN pnr_bookings pb ON tp.pnr_number = pb.pnr_number
    WHERE pb.train_number = p_train_number
      AND pb.journey_date = p_journey_date
      AND pb.class_code = p_class_code
      AND tp.current_status = 'RAC';
    
    SELECT 
        COALESCE(MAX(rac_or_wl_number), 0)
    INTO v_wl_count
    FROM ticket_passengers tp
    JOIN pnr_bookings pb ON tp.pnr_number = pb.pnr_number
    WHERE pb.train_number = p_train_number
      AND pb.journey_date = p_journey_date
      AND pb.class_code = p_class_code
      AND tp.current_status = 'WL';
    
    -- Process each passenger
    FOR i IN 0..(v_passenger_count - 1) LOOP
        v_passenger := p_passengers->i;
        
        -- Calculate fare for this passenger
        v_fare := fn_calculate_dynamic_fare(
            p_train_number,
            p_class_code,
            p_from_stop_seq,
            p_to_stop_seq,
            p_journey_date,
            p_quota_type,
            (v_passenger->>'age')::INTEGER
        );
        v_total_fare := v_total_fare + v_fare;
        
        -- Try to find available berth with priority logic
        SELECT bi.berth_id, tc.coach_designator, bi.berth_number, bi.berth_type
        INTO v_available_berth_id, v_allocated_coach, v_allocated_berth_number, v_allocated_berth_type
        FROM berths_inventory bi
        JOIN train_coaches tc ON bi.coach_id = tc.coach_id
        WHERE tc.train_number = p_train_number
          AND tc.class_code = p_class_code
          -- Priority 1: Senior citizen quota for age >= 60
          AND (
              (
                  (v_passenger->>'age')::INTEGER >= 60 
                  AND bi.is_senior_citizen_quota = TRUE
              )
              OR bi.is_senior_citizen_quota = FALSE
          )
          -- Priority 2: Ladies quota for females
          AND (
              (
                  v_passenger->>'gender' = 'Female'
                  AND bi.is_ladies_quota = TRUE
              )
              OR bi.is_ladies_quota = FALSE
          )
          -- Priority 3: Lower Berth for seniors and ladies
          AND (
              (
                  ((v_passenger->>'age')::INTEGER >= 60 OR 
                   (v_passenger->>'gender' = 'Female' AND (v_passenger->>'age')::INTEGER >= 45))
                  AND bi.berth_type = 'LB'
              )
              OR bi.berth_type != 'LB'
          )
          -- Check no overlapping segment lock exists
          AND NOT EXISTS (
              SELECT 1 FROM berth_segment_locks bsl
              WHERE bsl.berth_id = bi.berth_id
                AND bsl.train_number = p_train_number
                AND bsl.journey_date = p_journey_date
                AND bsl.lock_status = 'BOOKED'
                AND NOT (bsl.to_stop_seq <= p_from_stop_seq OR bsl.from_stop_seq >= p_to_stop_seq)
          )
        ORDER BY 
            CASE WHEN bi.berth_type = 'LB' THEN 1 ELSE 2 END,
            bi.berth_id
        LIMIT 1
        FOR UPDATE;  -- Row-level lock for concurrency control
        
        -- Insert ticket passenger
        INSERT INTO ticket_passengers (
            pnr_number, passenger_name, age, gender, berth_preference,
            booking_status, current_status, allocated_coach, allocated_berth_number,
            allocated_berth_type, rac_or_wl_number, fare_component
        ) VALUES (
            p_pnr_number,
            v_passenger->>'name',
            (v_passenger->>'age')::INTEGER,
            v_passenger->>'gender',
            v_passenger->>'berth_preference',
            CASE 
                WHEN v_available_berth_id IS NOT NULL THEN 'CNF'
                WHEN v_rac_count < 10 THEN 'RAC'  -- Allow up to 10 RAC per train
                ELSE 'WL'
            END,
            CASE 
                WHEN v_available_berth_id IS NOT NULL THEN 'CNF'
                WHEN v_rac_count < 10 THEN 'RAC'
                ELSE 'WL'
            END,
            CASE WHEN v_available_berth_id IS NOT NULL THEN v_allocated_coach ELSE NULL END,
            CASE WHEN v_available_berth_id IS NOT NULL THEN v_allocated_berth_number ELSE NULL END,
            CASE WHEN v_available_berth_id IS NOT NULL THEN v_allocated_berth_type ELSE NULL END,
            CASE 
                WHEN v_available_berth_id IS NOT NULL THEN NULL
                WHEN v_rac_count < 10 THEN v_rac_count + 1
                ELSE v_wl_count + 1
            END,
            v_fare
        ) RETURNING ticket_passenger_id INTO v_ticket_passenger_id;
        
        -- If berth allocated, create segment lock
        IF v_available_berth_id IS NOT NULL THEN
            INSERT INTO berth_segment_locks (
                train_number, journey_date, berth_id, from_stop_seq, to_stop_seq,
                ticket_passenger_id, lock_status
            ) VALUES (
                p_train_number, p_journey_date, v_available_berth_id,
                p_from_stop_seq, p_to_stop_seq, v_ticket_passenger_id, 'BOOKED'
            );
            v_confirmed_count := v_confirmed_count + 1;
        ELSIF v_rac_count < 10 THEN
            v_rac_count := v_rac_count + 1;
        ELSE
            v_wl_count := v_wl_count + 1;
        END IF;
        
        -- Reset for next passenger
        v_available_berth_id := NULL;
    END LOOP;
    
    -- Determine overall booking status
    IF v_confirmed_count = v_passenger_count THEN
        v_overall_status := 'CONFIRMED';
    ELSIF v_confirmed_count > 0 THEN
        v_overall_status := 'PARTIAL';
    ELSE
        v_overall_status := 'WAITLISTED';
    END IF;
    
    -- Create PNR booking record
    INSERT INTO pnr_bookings (
        pnr_number, user_id, train_number, journey_date, boarding_station,
        destination_station, from_stop_seq, to_stop_seq, class_code, quota_type,
        booking_timestamp, overall_status, total_fare_paid, chart_prepared
    ) SELECT
        p_pnr_number, p_user_id, p_train_number, p_journey_date,
        trs1.station_code, trs2.station_code,
        p_from_stop_seq, p_to_stop_seq, p_class_code, p_quota_type,
        CURRENT_TIMESTAMP, v_overall_status, v_total_fare, FALSE
    FROM train_route_stops trs1
    CROSS JOIN train_route_stops trs2
    WHERE trs1.train_number = p_train_number AND trs1.stop_sequence_number = p_from_stop_seq
      AND trs2.train_number = p_train_number AND trs2.stop_sequence_number = p_to_stop_seq;
    
    -- Create payment transaction
    INSERT INTO payment_transactions (
        pnr_number, payment_gateway_ref, payment_method, amount_charged,
        refund_amount, payment_status, txn_timestamp
    ) VALUES (
        p_pnr_number, 'PG' || p_pnr_number, p_payment_method, v_total_fare,
        0, 'SUCCESS', CURRENT_TIMESTAMP
    );
    
    p_status := 'Booking successful: ' || v_overall_status;
    
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END;
 LANGUAGE plpgsql;

-- Procedure: Prepare Reservation Chart
CREATE OR REPLACE PROCEDURE sp_prepare_reservation_chart(
    p_train_number INTEGER,
    p_journey_date DATE
) AS 
DECLARE
    v_wl_passenger RECORD;
    v_refund_amount DECIMAL(10,2);
BEGIN
    -- Update chart_prepared flag
    UPDATE pnr_bookings
    SET chart_prepared = TRUE
    WHERE train_number = p_train_number AND journey_date = p_journey_date;
    
    -- Finalize all passenger statuses
    UPDATE ticket_passengers tp
    SET current_status = booking_status
    FROM pnr_bookings pb
    WHERE tp.pnr_number = pb.pnr_number
      AND pb.train_number = p_train_number
      AND pb.journey_date = p_journey_date;
    
    -- Process refunds for waitlisted passengers
    FOR v_wl_passenger IN
        SELECT tp.ticket_passenger_id, tp.pnr_number, tp.fare_component
        FROM ticket_passengers tp
        JOIN pnr_bookings pb ON tp.pnr_number = pb.pnr_number
        WHERE pb.train_number = p_train_number
          AND pb.journey_date = p_journey_date
          AND tp.current_status = 'WL'
    LOOP
        -- 100% refund for WL passengers
        UPDATE payment_transactions
        SET refund_amount = refund_amount + v_wl_passenger.fare_component,
            payment_status = 'REFUNDED'
        WHERE pnr_number = v_wl_passenger.pnr_number;
    END LOOP;
    
END;
 LANGUAGE plpgsql;

-- ========================================
-- PART 5: TRIGGERS (Auto Waitlist Promotion)
-- ========================================

-- Trigger Function: Auto-promote RAC/WL on cancellation
CREATE OR REPLACE FUNCTION fn_auto_promote_on_cancellation()
RETURNS TRIGGER AS 
DECLARE
    v_cancelled_pnr CHAR(10);
    v_train_number INTEGER;
    v_journey_date DATE;
    v_class_code VARCHAR(5);
    v_freed_coach VARCHAR(10);
    v_freed_berth_number VARCHAR(10);
    v_freed_berth_id INTEGER;
    v_from_stop_seq INTEGER;
    v_to_stop_seq INTEGER;
    v_promoted_passenger RECORD;
    v_refund_amount DECIMAL(10,2);
    v_clerkage_pct DECIMAL(5,2);
    v_hours_before_journey INTEGER;
BEGIN
    -- Only process if status changed to 'CAN'
    IF NEW.current_status = 'CAN' AND OLD.current_status != 'CAN' THEN
        
        -- Get booking details
        SELECT pb.pnr_number, pb.train_number, pb.journey_date, pb.class_code,
               pb.from_stop_seq, pb.to_stop_seq,
               NEW.allocated_coach, NEW.allocated_berth_number
        INTO v_cancelled_pnr, v_train_number, v_journey_date, v_class_code,
             v_from_stop_seq, v_to_stop_seq, v_freed_coach, v_freed_berth_number
        FROM pnr_bookings pb
        WHERE pb.pnr_number = NEW.pnr_number;
        
        -- Calculate clerkage based on time before journey
        v_hours_before_journey := EXTRACT(EPOCH FROM (v_journey_date - CURRENT_DATE)) / 3600;
        IF v_hours_before_journey > 48 THEN
            v_clerkage_pct := 10;
        ELSIF v_hours_before_journey BETWEEN 12 AND 48 THEN
            v_clerkage_pct := 25;
        ELSE
            v_clerkage_pct := 50;
        END IF;
        
        -- Calculate refund (fare - clerkage)
        v_refund_amount := NEW.fare_component * (1 - v_clerkage_pct / 100);
        
        -- Update payment transaction with refund
        UPDATE payment_transactions
        SET refund_amount = refund_amount + v_refund_amount,
            payment_status = 'PARTIAL_REFUND'
        WHERE pnr_number = v_cancelled_pnr;
        
        -- If berth was allocated, release the segment lock
        IF NEW.allocated_berth_number IS NOT NULL THEN
            
            -- Get berth_id
            SELECT bi.berth_id INTO v_freed_berth_id
            FROM berths_inventory bi
            JOIN train_coaches tc ON bi.coach_id = tc.coach_id
            WHERE tc.coach_designator = v_freed_coach
              AND bi.berth_number = v_freed_berth_number
              AND tc.train_number = v_train_number;
            
            -- Release the lock
            UPDATE berth_segment_locks
            SET lock_status = 'RELEASED'
            WHERE ticket_passenger_id = NEW.ticket_passenger_id;
            
            -- Find highest priority RAC passenger for promotion to CNF
            SELECT tp.ticket_passenger_id, tp.pnr_number, tp.passenger_name,
                   tp.current_status, tp.rac_or_wl_number
            INTO v_promoted_passenger
            FROM ticket_passengers tp
            JOIN pnr_bookings pb ON tp.pnr_number = pb.pnr_number
            WHERE pb.train_number = v_train_number
              AND pb.journey_date = v_journey_date
              AND pb.class_code = v_class_code
              AND tp.current_status = 'RAC'
              -- Check overlapping segment
              AND NOT (pb.to_stop_seq <= v_from_stop_seq OR pb.from_stop_seq >= v_to_stop_seq)
            ORDER BY tp.rac_or_wl_number
            LIMIT 1;
            
            -- If RAC passenger found, promote to CNF
            IF FOUND THEN
                -- Update passenger to CNF
                UPDATE ticket_passengers
                SET current_status = 'CNF',
                    allocated_coach = v_freed_coach,
                    allocated_berth_number = v_freed_berth_number,
                    allocated_berth_type = NEW.allocated_berth_type,
                    rac_or_wl_number = NULL
                WHERE ticket_passenger_id = v_promoted_passenger.ticket_passenger_id;
                
                -- Create new segment lock for promoted passenger
                UPDATE berth_segment_locks
                SET ticket_passenger_id = v_promoted_passenger.ticket_passenger_id,
                    lock_status = 'BOOKED'
                WHERE berth_id = v_freed_berth_id
                  AND train_number = v_train_number
                  AND journey_date = v_journey_date
                  AND lock_status = 'RELEASED'
                LIMIT 1;
                
                -- Log the promotion
                INSERT INTO waitlist_promotion_audit_log (
                    event_timestamp, train_number, journey_date,
                    cancelled_pnr, cancelled_passenger_id,
                    freed_coach, freed_berth_number,
                    promoted_pnr, promoted_passenger_id,
                    previous_status, new_status, refund_processed
                ) VALUES (
                    CURRENT_TIMESTAMP, v_train_number, v_journey_date,
                    v_cancelled_pnr, NEW.ticket_passenger_id,
                    v_freed_coach, v_freed_berth_number,
                    v_promoted_passenger.pnr_number, v_promoted_passenger.ticket_passenger_id,
                    'RAC', 'CNF', FALSE
                );
                
                -- Now promote WL 1 to RAC
                SELECT tp.ticket_passenger_id, tp.pnr_number, tp.current_status
                INTO v_promoted_passenger
                FROM ticket_passengers tp
                JOIN pnr_bookings pb ON tp.pnr_number = pb.pnr_number
                WHERE pb.train_number = v_train_number
                  AND pb.journey_date = v_journey_date
                  AND pb.class_code = v_class_code
                  AND tp.current_status = 'WL'
                ORDER BY tp.rac_or_wl_number
                LIMIT 1;
                
                IF FOUND THEN
                    -- Promote WL to RAC
                    UPDATE ticket_passengers
                    SET current_status = 'RAC',
                        rac_or_wl_number = 1
                    WHERE ticket_passenger_id = v_promoted_passenger.ticket_passenger_id;
                    
                    -- Decrement all remaining WL numbers
                    UPDATE ticket_passengers tp
                    SET rac_or_wl_number = rac_or_wl_number - 1
                    FROM pnr_bookings pb
                    WHERE tp.pnr_number = pb.pnr_number
                      AND pb.train_number = v_train_number
                      AND pb.journey_date = v_journey_date
                      AND pb.class_code = v_class_code
                      AND tp.current_status = 'WL'
                      AND tp.ticket_passenger_id != v_promoted_passenger.ticket_passenger_id;
                    
                    -- Log WL to RAC promotion
                    INSERT INTO waitlist_promotion_audit_log (
                        event_timestamp, train_number, journey_date,
                        cancelled_pnr, cancelled_passenger_id,
                        freed_coach, freed_berth_number,
                        promoted_pnr, promoted_passenger_id,
                        previous_status, new_status, refund_processed
                    ) VALUES (
                        CURRENT_TIMESTAMP, v_train_number, v_journey_date,
                        NULL, NULL, NULL, NULL,
                        v_promoted_passenger.pnr_number, v_promoted_passenger.ticket_passenger_id,
                        'WL', 'RAC', FALSE
                    );
                END IF;
            END IF;
        END IF;
    END IF;
    
    RETURN NEW;
END;
 LANGUAGE plpgsql;

-- Create trigger
CREATE TRIGGER trg_auto_promote_on_cancellation
AFTER UPDATE ON ticket_passengers
FOR EACH ROW
WHEN (NEW.current_status = 'CAN' AND OLD.current_status != 'CAN')
EXECUTE FUNCTION fn_auto_promote_on_cancellation();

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

