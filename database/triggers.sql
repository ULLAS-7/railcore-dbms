-- ============================================================================
-- RailCore 3.0: Database Triggers (SQLite Native)
-- Enforces automatic seat release, refund ledger update, RAC -> CNF promotion,
-- WL -> RAC advancement, and immutable audit logging on SQL UPDATE.
-- ============================================================================

-- Trigger 1: Prevent booking on a CANCELLED or CHART_PREPARED train run
CREATE TRIGGER IF NOT EXISTS trg_block_booking_on_closed_run
BEFORE INSERT ON bookings
FOR EACH ROW
WHEN (SELECT run_status FROM train_runs WHERE run_id = NEW.run_id) IN ('CANCELLED', 'CHART_PREPARED', 'DEPARTED')
BEGIN
    SELECT RAISE(ABORT, 'Bookings are closed: train run is CANCELLED, CHART_PREPARED, or DEPARTED.');
END;

-- Trigger 2: Automatic Cancellation Cleanup, Refund & Waitlist Promotion Cascade
-- Fires when any booking_passengers row transitions to 'CAN' from another status.
-- Works identically whether triggered by API or direct SQL UPDATE in SQL Studio!
CREATE TRIGGER IF NOT EXISTS trg_auto_promote_on_cancellation
AFTER UPDATE OF current_status ON booking_passengers
FOR EACH ROW
WHEN NEW.current_status = 'CAN' AND OLD.current_status != 'CAN'
BEGIN
    -- 1. Release all BOOKED segment legs held by this cancelled passenger
    UPDATE seat_allocations
    SET status = 'RELEASED'
    WHERE passenger_id = OLD.passenger_id AND status = 'BOOKED';

    -- 2. Apply simulated 10% clerkage refund (90% refunded) to payments ledger
    UPDATE payments
    SET refund_paise = refund_paise + CAST(OLD.fare_paise * 90 / 100 AS INTEGER),
        payment_status = CASE
            WHEN refund_paise + CAST(OLD.fare_paise * 90 / 100 AS INTEGER) >= amount_paise THEN 'REFUNDED'
            ELSE 'PARTIAL_REFUND'
        END
    WHERE pnr_number = OLD.pnr_number;

    -- 3. Update parent booking overall_status if all passengers under PNR are cancelled
    UPDATE bookings
    SET overall_status = CASE
        WHEN NOT EXISTS (
            SELECT 1 FROM booking_passengers
            WHERE pnr_number = OLD.pnr_number AND current_status != 'CAN'
        ) THEN 'CANCELLED'
        WHEN EXISTS (
            SELECT 1 FROM booking_passengers
            WHERE pnr_number = OLD.pnr_number AND current_status IN ('RAC', 'WL')
        ) THEN 'PARTIAL'
        ELSE 'CONFIRMED'
    END
    WHERE pnr_number = OLD.pnr_number;

    -- 4. Record the cancellation event in promotion_audit_logs
    INSERT INTO promotion_audit_logs (
        run_id, cancelled_pnr, cancelled_passenger_id, freed_berth_id,
        promoted_pnr, promoted_passenger_id, previous_status, new_status, refund_paise, notes
    )
    VALUES (
        (SELECT run_id FROM bookings WHERE pnr_number = OLD.pnr_number),
        OLD.pnr_number,
        OLD.passenger_id,
        OLD.allocated_berth_id,
        NULL,
        NULL,
        OLD.current_status,
        'CAN',
        CAST(OLD.fare_paise * 90 / 100 AS INTEGER),
        'Passenger cancelled; segment legs released & 90% simulated refund credited'
    );

    -- 5. Promote the highest-priority eligible RAC passenger whose segment fits the freed berth
    --    (Only runs if a physical berth was freed and an eligible RAC passenger exists)
    UPDATE booking_passengers
    SET current_status = 'CNF',
        allocated_berth_id = OLD.allocated_berth_id,
        rac_or_wl_number = NULL
    WHERE passenger_id = (
        SELECT bp_rac.passenger_id
        FROM booking_passengers bp_rac
        JOIN bookings b_rac ON bp_rac.pnr_number = b_rac.pnr_number
        JOIN bookings b_can ON b_can.pnr_number = OLD.pnr_number
        WHERE OLD.allocated_berth_id IS NOT NULL
          AND b_rac.run_id = b_can.run_id
          AND b_rac.class_code = b_can.class_code
          AND bp_rac.current_status = 'RAC'
          AND NOT EXISTS (
              SELECT 1 FROM seat_allocations sa_chk
              WHERE sa_chk.run_id = b_rac.run_id
                AND sa_chk.berth_id = OLD.allocated_berth_id
                AND sa_chk.status = 'BOOKED'
                AND sa_chk.leg_seq >= b_rac.from_stop_seq
                AND sa_chk.leg_seq < b_rac.to_stop_seq
          )
        ORDER BY bp_rac.rac_or_wl_number ASC, bp_rac.passenger_id ASC
        LIMIT 1
    );
END;

-- Trigger 3: When an RAC passenger is promoted to CNF with an allocated berth,
-- automatically lock their route legs in seat_allocations, log the promotion,
-- and advance the top WL passenger to RAC!
CREATE TRIGGER IF NOT EXISTS trg_finalize_rac_promotion
AFTER UPDATE OF current_status ON booking_passengers
FOR EACH ROW
WHEN NEW.current_status = 'CNF' AND OLD.current_status = 'RAC' AND NEW.allocated_berth_id IS NOT NULL
BEGIN
    -- Lock every route leg [from_stop_seq, to_stop_seq - 1] for the newly promoted CNF passenger
    INSERT INTO seat_allocations (run_id, berth_id, leg_seq, passenger_id, status)
    SELECT b.run_id, NEW.allocated_berth_id, trs.stop_sequence_number, NEW.passenger_id, 'BOOKED'
    FROM bookings b
    JOIN train_runs tr ON b.run_id = tr.run_id
    JOIN train_route_stops trs ON trs.train_number = tr.train_number
    WHERE b.pnr_number = NEW.pnr_number
      AND trs.stop_sequence_number >= b.from_stop_seq
      AND trs.stop_sequence_number < b.to_stop_seq;

    -- Refresh parent booking status of promoted passenger
    UPDATE bookings
    SET overall_status = CASE
        WHEN NOT EXISTS (
            SELECT 1 FROM booking_passengers
            WHERE pnr_number = NEW.pnr_number AND current_status != 'CNF'
        ) THEN 'CONFIRMED'
        ELSE 'PARTIAL'
    END
    WHERE pnr_number = NEW.pnr_number;

    -- Log RAC -> CNF promotion in audit table
    INSERT INTO promotion_audit_logs (
        run_id, cancelled_pnr, cancelled_passenger_id, freed_berth_id,
        promoted_pnr, promoted_passenger_id, previous_status, new_status, refund_paise, notes
    )
    VALUES (
        (SELECT run_id FROM bookings WHERE pnr_number = NEW.pnr_number),
        COALESCE((SELECT cancelled_pnr FROM promotion_audit_logs ORDER BY audit_id DESC LIMIT 1), NEW.pnr_number),
        COALESCE((SELECT cancelled_passenger_id FROM promotion_audit_logs ORDER BY audit_id DESC LIMIT 1), 0),
        NEW.allocated_berth_id,
        NEW.pnr_number,
        NEW.passenger_id,
        'RAC',
        'CNF',
        0,
        'Auto-promoted from RAC to CNF with freed berth lock'
    );

    -- Advance WL 1 -> RAC (reusing freed RAC slot number)
    UPDATE booking_passengers
    SET current_status = 'RAC',
        rac_or_wl_number = OLD.rac_or_wl_number
    WHERE passenger_id = (
        SELECT bp_wl.passenger_id
        FROM booking_passengers bp_wl
        JOIN bookings b_wl ON bp_wl.pnr_number = b_wl.pnr_number
        JOIN bookings b_prom ON b_prom.pnr_number = NEW.pnr_number
        WHERE b_wl.run_id = b_prom.run_id
          AND b_wl.class_code = b_prom.class_code
          AND bp_wl.current_status = 'WL'
        ORDER BY bp_wl.rac_or_wl_number ASC, bp_wl.passenger_id ASC
        LIMIT 1
    );

    -- Decrement remaining WL queue numbers by 1
    UPDATE booking_passengers
    SET rac_or_wl_number = rac_or_wl_number - 1
    WHERE current_status = 'WL'
      AND rac_or_wl_number > 1
      AND pnr_number IN (
          SELECT b2.pnr_number FROM bookings b2
          JOIN bookings b_prom ON b_prom.pnr_number = NEW.pnr_number
          WHERE b2.run_id = b_prom.run_id AND b2.class_code = b_prom.class_code
      );
END;

-- Trigger 4: Log WL -> RAC promotion in audit log
CREATE TRIGGER IF NOT EXISTS trg_log_wl_to_rac
AFTER UPDATE OF current_status ON booking_passengers
FOR EACH ROW
WHEN NEW.current_status = 'RAC' AND OLD.current_status = 'WL'
BEGIN
    INSERT INTO promotion_audit_logs (
        run_id, cancelled_pnr, cancelled_passenger_id, freed_berth_id,
        promoted_pnr, promoted_passenger_id, previous_status, new_status, refund_paise, notes
    )
    VALUES (
        (SELECT run_id FROM bookings WHERE pnr_number = NEW.pnr_number),
        COALESCE((SELECT cancelled_pnr FROM promotion_audit_logs ORDER BY audit_id DESC LIMIT 1), NEW.pnr_number),
        COALESCE((SELECT cancelled_passenger_id FROM promotion_audit_logs ORDER BY audit_id DESC LIMIT 1), 0),
        NULL,
        NEW.pnr_number,
        NEW.passenger_id,
        'WL',
        'RAC',
        0,
        'Auto-advanced from Waitlist (WL) to RAC after RAC vacancy'
    );
END;
