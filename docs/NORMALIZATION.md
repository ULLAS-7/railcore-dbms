# RailCore 3.0 — Normalization Proof (`NORMALIZATION.md`)

## 1. Unnormalized Form (UNF)
Consider a naive single-table railway reservation log:
`UNF_Booking(pnr, user_name, user_email, train_no, train_name, stops_csv, journey_date, passenger_names_csv, coach, seat_no, base_rate, gst_pct, total_fare)`
- **Problems:** Repeating groups (`stops_csv`, `passenger_names_csv`), insertion anomaly (cannot add a train without a booking), update anomaly (changing train name requires updating every booking), deletion anomaly (deleting last booking loses station/train info).

## 2. First Normal Form (1NF)
- Every attribute is atomic; repeating groups are separated into discrete rows:
  - `train_route_stops` stores one row per `(train_number, stop_sequence_number)`.
  - `booking_passengers` stores one row per traveler under a `pnr_number`.

## 3. Second Normal Form (2NF)
- Eliminates **partial functional dependencies** on composite keys:
  - In `train_route_stops`, `(train_number, stop_sequence_number)` determines `arrival_time`, `departure_time`, `distance_from_origin_km`.
  - Station details (`station_name`, `city`, `state`, `num_platforms`) depend only on `station_code`, so they are isolated in `stations`.
  - Train metadata (`train_name`, `train_type`, `base_speed_kmph`) depends only on `train_number`, so it is isolated in `trains`.

## 4. Third Normal Form (3NF)
- Eliminates **transitive functional dependencies** ($X \to Y \to Z$):
  - `pnr_number -> (train_number, class_code) -> (base_rate_paise_per_km, gst_pct)`: Pricing rules are moved to `fare_rules(train_type, class_code)`.
  - `user_id -> (full_name, email, dob, gender)`: User profile attributes are moved to `users`.
  - `run_id -> (train_number, journey_date, run_status)`: Dated run state is separated from recurring `trains`.

## 5. Boyce-Codd Normal Form (BCNF)
A relation is in BCNF iff for every non-trivial functional dependency $X \to Y$, $X$ is a superkey:
- `stations`: `station_code` is PK and sole determinant.
- `trains`: `train_number` is PK and sole determinant.
- `train_route_stops`: Candidate keys `(train_number, stop_sequence_number)` and `(train_number, station_code)` both uniquely determine the row; `route_stop_id` is surrogate PK.
- `coaches`: `coach_id` is PK; `(train_number, coach_designator)` and `(train_number, coach_position)` are candidate keys.
- `berths`: `berth_id` is PK; `(coach_id, berth_number)` is a candidate key.
- `seat_allocations`: `allocation_id` is PK; partial unique index `(run_id, berth_id, leg_seq) WHERE status='BOOKED'` enforces leg-level uniqueness.
- **Lossless Join & Dependency Preservation:** Every decomposition joins losslessly via primary/foreign keys and preserves all functional dependencies without cross-table triggers needed for basic key invariants.
