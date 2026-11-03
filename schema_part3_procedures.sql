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

