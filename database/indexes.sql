-- ============================================================================
-- RailCore 3.0: Strategic Indexes & Segment-Leg Uniqueness Enforcement
-- ============================================================================

-- CRITICAL DB-LEVEL CONCURRENCY & SEGMENT INVARIANT:
-- Guarantees at the engine level that two overlapping BOOKED reservations
-- can NEVER occupy the same physical berth on the same train run & route leg.
CREATE UNIQUE INDEX IF NOT EXISTS uq_active_seat_leg
    ON seat_allocations(run_id, berth_id, leg_seq)
    WHERE status = 'BOOKED';

CREATE INDEX IF NOT EXISTS idx_route_stops_train_seq
    ON train_route_stops(train_number, stop_sequence_number);

CREATE INDEX IF NOT EXISTS idx_route_stops_station
    ON train_route_stops(station_code, departure_time);

CREATE INDEX IF NOT EXISTS idx_train_runs_date
    ON train_runs(journey_date, train_number);

CREATE INDEX IF NOT EXISTS idx_coaches_train_class
    ON coaches(train_number, class_code);

CREATE INDEX IF NOT EXISTS idx_bookings_run_class
    ON bookings(run_id, class_code, overall_status);

CREATE INDEX IF NOT EXISTS idx_bookings_user
    ON bookings(user_id, booking_timestamp);

CREATE INDEX IF NOT EXISTS idx_passengers_pnr_status
    ON booking_passengers(pnr_number, current_status);

CREATE INDEX IF NOT EXISTS idx_allocations_passenger
    ON seat_allocations(passenger_id, status);

CREATE INDEX IF NOT EXISTS idx_audit_run_time
    ON promotion_audit_logs(run_id, event_timestamp);
