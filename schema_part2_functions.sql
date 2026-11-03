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

