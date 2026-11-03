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

