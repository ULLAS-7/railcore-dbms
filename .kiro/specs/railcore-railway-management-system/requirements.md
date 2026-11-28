# Requirements Document

## Introduction

RailCore is a production-grade Railway Management and Dynamic Reservation Database System modeled after Indian Railways/IRCTC mechanics. The system manages train schedules, multi-segment berth allocation, dynamic fare calculation, real-time seat availability, automated waitlist promotion, and comprehensive railway analytics. The system implements ACID-compliant transactions for concurrent booking scenarios (Tatkal rush), intelligent berth reuse across non-overlapping journey segments, and automatic promotion of RAC/Waitlisted passengers upon cancellation.

## Glossary

- **RailCore_System**: The complete railway management and reservation database system
- **Database_Engine**: PostgreSQL or MySQL 8.0+ compliant relational database management system
- **Station**: A railway station entity with unique station code, location, and platform information
- **Train**: A railway service entity with unique train number, type classification, and operational parameters
- **Route_Stop**: A specific stop in a train's journey with sequence, timing, and distance information
- **Coach**: A railway carriage attached to a train with specific class designation and berth capacity
- **Berth**: An individual seat or sleeping accommodation within a coach
- **Berth_Segment_Lock**: A reservation lock on a berth for a specific journey segment (from_stop to to_stop)
- **Passenger_User**: A registered user of the system with KYC and concession eligibility information
- **PNR**: Passenger Name Record - a unique 10-digit booking identifier
- **Ticket_Passenger**: An individual passenger entry within a PNR booking
- **Booking_Status**: Current status of a passenger (CNF: Confirmed, RAC: Reservation Against Cancellation, WL: Waitlisted, CAN: Cancelled)
- **Quota_Type**: Booking category (GN: General, TQ: Tatkal, LD: Ladies, SS: Senior Citizen)
- **Class_Code**: Train coach class (1A: First AC, 2A: Second AC, 3A: Third AC, SL: Sleeper, CC: Chair Car, EC: Executive Chair)
- **Berth_Type**: Type of berth (LB: Lower Berth, MB: Middle Berth, UB: Upper Berth, SL: Side Lower, SU: Side Upper, WS: Window Seat, MS: Middle Seat, AS: Aisle Seat)
- **Dynamic_Flexi_Fare**: Surge pricing mechanism that increases fare by 10% for every 10% of berths booked, capped at 1.5x base fare
- **Chart_Preparation**: Final reservation chart generation process that locks further bookings and finalizes all passenger statuses
- **Auto_Promotion**: Automated process of upgrading RAC/WL passengers to confirmed status when berths become available
- **Fare_Component**: Individual passenger's calculated fare including base fare, surcharges, discounts, and taxes
- **Payment_Gateway**: External payment processing service integration
- **Audit_Log**: Historical record of waitlist promotion events for traceability
- **BCNF**: Boyce-Codd Normal Form - database normalization standard
- **ACID**: Atomicity, Consistency, Isolation, Durability - transaction properties
- **Concession_Type**: Passenger discount eligibility (Senior_Citizen, Student, Divyangjan, Defense)
- **Train_Type**: Classification of train service (Vande_Bharat, Rajdhani, Shatabdi, Superfast, Express)
- **KYC**: Know Your Customer - identity verification status
- **Tatkal**: Last-minute booking scheme with higher charges and limited booking window
- **Railway_Zone**: Administrative division of Indian Railways (Southern, Western, Northern, etc.)
- **Running_Days_Bitmask**: Binary representation of days train operates (0000001 to 1111111 for Sun-Sat)
- **Clerkage_Deduction**: Administrative charge deducted from refund amount upon cancellation
- **Segment_Wise_Availability**: Berth availability calculated for specific origin-destination pairs within a train's route
- **Multi_Leg_Reuse**: Capability to allocate the same berth to different passengers for non-overlapping journey segments

## Requirements

### Requirement 1: Database Schema Management

**User Story:** As a database administrator, I want a normalized BCNF schema with 12 tables, so that data integrity is maintained and redundancy is eliminated.

#### Acceptance Criteria

1. THE Database_Engine SHALL create a table named stations with columns station_code (PK, VARCHAR(10)), station_name (VARCHAR(200)), railway_zone (VARCHAR(50)), city (VARCHAR(100)), state (VARCHAR(100)), num_platforms (INTEGER), latitude (DECIMAL(9,6)), longitude (DECIMAL(9,6))
2. THE Database_Engine SHALL create a table named trains with columns train_number (PK, INTEGER), train_name (VARCHAR(200)), train_type (ENUM), running_days_bitmask (CHAR(7)), is_dynamic_fare_enabled (BOOLEAN), base_speed_kmph (DECIMAL(5,2))
3. THE Database_Engine SHALL create a table named train_route_stops with columns route_stop_id (PK, INTEGER), train_number (FK), station_code (FK), stop_sequence_number (INTEGER), arrival_time (TIME), departure_time (TIME), halt_minutes (INTEGER), distance_from_origin_km (DECIMAL(8,2)), day_of_journey (INTEGER), platform_number (INTEGER) with UNIQUE constraint on train_number and stop_sequence_number
4. THE Database_Engine SHALL create a table named train_coaches with columns coach_id (PK, INTEGER), train_number (FK), coach_position (INTEGER), coach_designator (VARCHAR(10)), class_code (ENUM), total_berths (INTEGER)
5. THE Database_Engine SHALL create a table named berths_inventory with columns berth_id (PK, INTEGER), coach_id (FK), berth_number (VARCHAR(10)), berth_type (ENUM), is_senior_citizen_quota (BOOLEAN), is_ladies_quota (BOOLEAN)
6. THE Database_Engine SHALL create a table named passengers_users with columns user_id (PK, INTEGER), full_name (VARCHAR(200)), email (VARCHAR(200) UNIQUE), phone (VARCHAR(15) UNIQUE), dob (DATE), gender (ENUM), kyc_verified (BOOLEAN), concession_type (ENUM), created_at (TIMESTAMP)
7. THE Database_Engine SHALL create a table named fare_rules with columns rule_id (PK, INTEGER), train_type (ENUM), class_code (ENUM), base_rate_per_km (DECIMAL(10,2)), reservation_charge (DECIMAL(10,2)), superfast_surcharge (DECIMAL(10,2)), tatkal_surcharge_pct (DECIMAL(5,2)), gst_pct (DECIMAL(5,2))
8. THE Database_Engine SHALL create a table named pnr_bookings with columns pnr_number (PK, CHAR(10)), user_id (FK), train_number (FK), journey_date (DATE), boarding_station (FK), destination_station (FK), from_stop_seq (INTEGER), to_stop_seq (INTEGER), class_code (ENUM), quota_type (ENUM), booking_timestamp (TIMESTAMP), overall_status (ENUM), total_fare_paid (DECIMAL(10,2)), chart_prepared (BOOLEAN)
9. THE Database_Engine SHALL create a table named ticket_passengers with columns ticket_passenger_id (PK, INTEGER), pnr_number (FK), passenger_name (VARCHAR(200)), age (INTEGER), gender (ENUM), berth_preference (ENUM), booking_status (ENUM), current_status (ENUM), allocated_coach (VARCHAR(10)), allocated_berth_number (VARCHAR(10)), allocated_berth_type (ENUM), rac_or_wl_number (INTEGER), fare_component (DECIMAL(10,2))
10. THE Database_Engine SHALL create a table named berth_segment_locks with columns lock_id (PK, INTEGER), train_number (FK), journey_date (DATE), berth_id (FK), from_stop_seq (INTEGER), to_stop_seq (INTEGER), ticket_passenger_id (FK), lock_status (ENUM)
11. THE Database_Engine SHALL create a table named payment_transactions with columns txn_id (PK, INTEGER), pnr_number (FK), payment_gateway_ref (VARCHAR(100)), payment_method (ENUM), amount_charged (DECIMAL(10,2)), refund_amount (DECIMAL(10,2)), payment_status (ENUM), txn_timestamp (TIMESTAMP)
12. THE Database_Engine SHALL create a table named waitlist_promotion_audit_log with columns audit_id (PK, INTEGER), event_timestamp (TIMESTAMP), train_number (INTEGER), journey_date (DATE), cancelled_pnr (CHAR(10)), cancelled_passenger_id (INTEGER), freed_coach (VARCHAR(10)), freed_berth_number (VARCHAR(10)), promoted_pnr (CHAR(10)), promoted_passenger_id (INTEGER), previous_status (ENUM), new_status (ENUM), refund_processed (BOOLEAN)

### Requirement 2: Foreign Key Constraints and Referential Integrity

**User Story:** As a database administrator, I want strict foreign key constraints with appropriate cascade rules, so that referential integrity is enforced automatically.

#### Acceptance Criteria

1. THE Database_Engine SHALL enforce foreign key constraint from train_route_stops.train_number to trains.train_number with ON DELETE CASCADE
2. THE Database_Engine SHALL enforce foreign key constraint from train_route_stops.station_code to stations.station_code with ON DELETE RESTRICT
3. THE Database_Engine SHALL enforce foreign key constraint from train_coaches.train_number to trains.train_number with ON DELETE CASCADE
4. THE Database_Engine SHALL enforce foreign key constraint from berths_inventory.coach_id to train_coaches.coach_id with ON DELETE CASCADE
5. THE Database_Engine SHALL enforce foreign key constraint from pnr_bookings.user_id to passengers_users.user_id with ON DELETE RESTRICT
6. THE Database_Engine SHALL enforce foreign key constraint from pnr_bookings.train_number to trains.train_number with ON DELETE RESTRICT
7. THE Database_Engine SHALL enforce foreign key constraint from pnr_bookings.boarding_station to stations.station_code with ON DELETE RESTRICT
8. THE Database_Engine SHALL enforce foreign key constraint from pnr_bookings.destination_station to stations.station_code with ON DELETE RESTRICT
9. THE Database_Engine SHALL enforce foreign key constraint from ticket_passengers.pnr_number to pnr_bookings.pnr_number with ON DELETE CASCADE
10. THE Database_Engine SHALL enforce foreign key constraint from berth_segment_locks.train_number to trains.train_number with ON DELETE CASCADE
11. THE Database_Engine SHALL enforce foreign key constraint from berth_segment_locks.berth_id to berths_inventory.berth_id with ON DELETE RESTRICT
12. THE Database_Engine SHALL enforce foreign key constraint from berth_segment_locks.ticket_passenger_id to ticket_passengers.ticket_passenger_id with ON DELETE CASCADE
13. THE Database_Engine SHALL enforce foreign key constraint from payment_transactions.pnr_number to pnr_bookings.pnr_number with ON DELETE CASCADE

### Requirement 3: Dynamic Fare Calculation Function

**User Story:** As a booking system, I want to calculate dynamic fares based on occupancy, passenger eligibility, and quota type, so that pricing reflects demand and passenger entitlements.

#### Acceptance Criteria

1. THE Database_Engine SHALL provide a function fn_calculate_dynamic_fare with parameters train_number (INTEGER), class_code (VARCHAR), from_stop_seq (INTEGER), to_stop_seq (INTEGER), journey_date (DATE), quota_type (VARCHAR), passenger_age (INTEGER) that returns DECIMAL(10,2)
2. WHEN fn_calculate_dynamic_fare is invoked, THE Database_Engine SHALL calculate journey distance by summing distance_from_origin_km between from_stop_seq and to_stop_seq from train_route_stops table
3. WHEN fn_calculate_dynamic_fare is invoked, THE Database_Engine SHALL retrieve base_rate_per_km, reservation_charge, superfast_surcharge, tatkal_surcharge_pct, and gst_pct from fare_rules table matching train_type and class_code
4. WHEN is_dynamic_fare_enabled is TRUE for the train, THE Database_Engine SHALL calculate berth occupancy percentage for the specified class_code, journey_date, and segment
5. WHEN is_dynamic_fare_enabled is TRUE for the train, THE Database_Engine SHALL apply surge pricing of 10% for every 10% of berths booked with maximum surge capped at 1.5x base fare
6. WHEN quota_type is Tatkal, THE Database_Engine SHALL add tatkal surcharge percentage to the base fare
7. WHEN passenger_age is greater than or equal to 60, THE Database_Engine SHALL apply 40% discount to the base fare amount
8. WHEN class_code is 1A, 2A, 3A, or CC, THE Database_Engine SHALL add GST percentage to the total fare
9. THE Database_Engine SHALL return the final calculated fare as sum of (base_fare + reservation_charge + superfast_surcharge + surge_amount + tatkal_surcharge - discount + gst_amount)

### Requirement 4: Ticket Booking with ACID Compliance

**User Story:** As a passenger, I want to book tickets with guaranteed seat allocation in high-concurrency scenarios, so that my booking is processed reliably during Tatkal rush hours.

#### Acceptance Criteria

1. THE Database_Engine SHALL provide a stored procedure sp_book_ticket_with_acid with parameters user_id (INTEGER), train_number (INTEGER), journey_date (DATE), from_stop_seq (INTEGER), to_stop_seq (INTEGER), class_code (VARCHAR), quota_type (VARCHAR), passenger_list (JSON array), payment_method (VARCHAR)
2. WHEN sp_book_ticket_with_acid is invoked, THE Database_Engine SHALL begin an explicit transaction with SERIALIZABLE isolation level
3. WHEN sp_book_ticket_with_acid is invoked, THE Database_Engine SHALL acquire row-level locks using SELECT FOR UPDATE on berth_segment_locks table for the specified train_number, journey_date, and class_code
4. WHEN sp_book_ticket_with_acid searches for available berths, THE Database_Engine SHALL identify berths where no overlapping segment lock exists between from_stop_seq and to_stop_seq for the journey_date
5. WHEN a passenger age is greater than or equal to 60 OR gender is Female and age is greater than or equal to 45, THE Database_Engine SHALL prioritize allocation of Lower Berth (LB) type berths
6. WHEN sufficient berths are available for all passengers, THE Database_Engine SHALL generate a unique 10-digit PNR, insert record in pnr_bookings with overall_status as CONFIRMED, insert ticket_passengers records with booking_status as CNF, insert berth_segment_locks records with lock_status as BOOKED, and calculate total_fare_paid using fn_calculate_dynamic_fare
7. WHEN berths are partially available, THE Database_Engine SHALL allocate CNF status to passengers with available berths and RAC or WL status to remaining passengers with sequential rac_or_wl_number
8. WHEN no berths are available, THE Database_Engine SHALL assign WL status to all passengers with sequential rac_or_wl_number starting from current maximum WL number plus 1
9. WHEN sp_book_ticket_with_acid completes successfully, THE Database_Engine SHALL insert a payment transaction record in payment_transactions table with payment_status as SUCCESS and commit the transaction
10. IF any error occurs during sp_book_ticket_with_acid execution, THEN THE Database_Engine SHALL rollback the entire transaction and return error details

### Requirement 5: Automatic Waitlist Promotion Trigger

**User Story:** As a waitlisted passenger, I want automatic promotion to confirmed status when cancellations occur, so that I receive berth allocation without manual intervention.

#### Acceptance Criteria

1. THE Database_Engine SHALL provide a trigger trg_auto_promote_on_cancellation that fires AFTER UPDATE on ticket_passengers table WHEN current_status changes to CAN
2. WHEN trg_auto_promote_on_cancellation fires, THE Database_Engine SHALL update berth_segment_locks record to set lock_status as RELEASED for the cancelled ticket_passenger_id
3. WHEN trg_auto_promote_on_cancellation fires, THE Database_Engine SHALL identify the highest priority RAC or WL passenger on the same train_number, journey_date, and class_code with overlapping journey segment
4. WHEN trg_auto_promote_on_cancellation identifies a RAC passenger, THE Database_Engine SHALL update the passenger's current_status to CNF, assign the freed allocated_coach and allocated_berth_number, and update berth_segment_locks with new ticket_passenger_id and lock_status as BOOKED
5. WHEN trg_auto_promote_on_cancellation identifies a WL passenger and RAC queue is empty, THE Database_Engine SHALL update the passenger's current_status to RAC and decrement rac_or_wl_number for all subsequent WL passengers
6. WHEN trg_auto_promote_on_cancellation completes a promotion, THE Database_Engine SHALL insert a record in waitlist_promotion_audit_log with event_timestamp, cancelled_pnr, cancelled_passenger_id, freed_coach, freed_berth_number, promoted_pnr, promoted_passenger_id, previous_status, and new_status
7. WHEN trg_auto_promote_on_cancellation fires, THE Database_Engine SHALL calculate refund amount by deducting clerkage charges from the cancelled passenger's fare_component and update payment_transactions table with refund_amount and payment_status as PARTIAL_REFUND

### Requirement 6: Reservation Chart Preparation

**User Story:** As a railway administrator, I want to prepare final reservation charts before departure, so that coach allocations are finalized and no further bookings are accepted.

#### Acceptance Criteria

1. THE Database_Engine SHALL provide a stored procedure sp_prepare_reservation_chart with parameters train_number (INTEGER), journey_date (DATE)
2. WHEN sp_prepare_reservation_chart is invoked, THE Database_Engine SHALL update chart_prepared column to TRUE in pnr_bookings table for all bookings matching train_number and journey_date
3. WHEN sp_prepare_reservation_chart is invoked, THE Database_Engine SHALL finalize all ticket_passengers records by setting current_status equal to booking_status for the specified train and journey_date
4. WHEN sp_prepare_reservation_chart is invoked, THE Database_Engine SHALL identify all ticket_passengers with current_status as WL for the specified train and journey_date
5. WHEN passengers with WL status are identified, THE Database_Engine SHALL calculate 100% refund amount for each passenger's fare_component
6. WHEN passengers with WL status are identified, THE Database_Engine SHALL update payment_transactions table with refund_amount equal to amount_charged and payment_status as REFUNDED for each affected PNR
7. WHEN sp_prepare_reservation_chart completes, THE Database_Engine SHALL prevent any new bookings for the specified train_number and journey_date by enforcing CHECK constraint on chart_prepared column

### Requirement 7: Live Seat Availability View

**User Story:** As a passenger searching for trains, I want to see real-time segment-wise seat availability with CNF/RAC/WL counts, so that I can make informed booking decisions.

#### Acceptance Criteria

1. THE Database_Engine SHALL provide a view vw_live_seat_availability_matrix with columns train_number, train_name, journey_date, class_code, from_station_code, to_station_code, from_stop_seq, to_stop_seq, total_berths, available_berths, rac_count, wl_count, occupancy_percentage, dynamic_surge_multiplier
2. WHEN vw_live_seat_availability_matrix is queried, THE Database_Engine SHALL calculate available_berths by counting berths in berths_inventory where no overlapping BOOKED segment lock exists in berth_segment_locks for the specified journey segment
3. WHEN vw_live_seat_availability_matrix is queried, THE Database_Engine SHALL calculate rac_count by counting ticket_passengers with current_status as RAC for the specified train, date, class, and segment
4. WHEN vw_live_seat_availability_matrix is queried, THE Database_Engine SHALL calculate wl_count by counting ticket_passengers with current_status as WL for the specified train, date, class, and segment
5. WHEN vw_live_seat_availability_matrix is queried, THE Database_Engine SHALL calculate occupancy_percentage as (total_berths minus available_berths) divided by total_berths multiplied by 100
6. WHEN vw_live_seat_availability_matrix is queried AND is_dynamic_fare_enabled is TRUE, THE Database_Engine SHALL calculate dynamic_surge_multiplier using the formula minimum of 1.5 and (1.0 plus (occupancy_percentage divided by 10 multiplied by 0.1))

### Requirement 8: Complete PNR Status View

**User Story:** As a passenger, I want to view complete journey details for my PNR including coach allocation, berth details, and station timings, so that I have all travel information in one place.

#### Acceptance Criteria

1. THE Database_Engine SHALL provide a view vw_pnr_complete_status with columns pnr_number, booking_timestamp, train_number, train_name, journey_date, boarding_station_name, destination_station_name, class_code, passenger_name, age, gender, current_status, allocated_coach, allocated_berth_number, allocated_berth_type, rac_or_wl_number, boarding_arrival_time, boarding_departure_time, destination_arrival_time, fare_component, overall_status, chart_prepared
2. WHEN vw_pnr_complete_status is queried, THE Database_Engine SHALL join pnr_bookings, ticket_passengers, trains, stations, and train_route_stops tables to retrieve complete booking information
3. WHEN vw_pnr_complete_status is queried, THE Database_Engine SHALL retrieve boarding station arrival and departure times from train_route_stops matching boarding_station and from_stop_seq
4. WHEN vw_pnr_complete_status is queried, THE Database_Engine SHALL retrieve destination station arrival time from train_route_stops matching destination_station and to_stop_seq

### Requirement 9: Station Digital Display Board View

**User Story:** As a passenger at a railway station, I want to see live arrivals and departures at my station within the next 4 hours, so that I can track my train's status.

#### Acceptance Criteria

1. THE Database_Engine SHALL provide a view vw_station_digital_display_board with columns station_code, station_name, train_number, train_name, scheduled_arrival, scheduled_departure, platform_number, train_type, origin_station, destination_station, day_of_journey
2. WHEN vw_station_digital_display_board is queried for a specific station_code, THE Database_Engine SHALL retrieve all trains scheduled to arrive or depart within 4 hours from current timestamp
3. WHEN vw_station_digital_display_board is queried, THE Database_Engine SHALL join train_route_stops, trains, and stations tables to retrieve schedule information
4. WHEN vw_station_digital_display_board is queried, THE Database_Engine SHALL order results by scheduled_departure time in ascending order

### Requirement 10: Railway Revenue Analytics View

**User Story:** As a railway administrator, I want comprehensive revenue analytics with occupancy rates, surge revenue, and cancellation metrics, so that I can optimize pricing and operations.

#### Acceptance Criteria

1. THE Database_Engine SHALL provide a view vw_railway_revenue_analytics with columns train_number, train_name, journey_date, class_code, total_bookings, confirmed_bookings, cancelled_bookings, total_revenue, base_fare_revenue, surge_revenue, tatkal_revenue, gst_collected, refund_amount, net_revenue, occupancy_rate, cancellation_rate
2. WHEN vw_railway_revenue_analytics is queried, THE Database_Engine SHALL calculate total_bookings by counting all ticket_passengers for the specified train, date, and class
3. WHEN vw_railway_revenue_analytics is queried, THE Database_Engine SHALL calculate confirmed_bookings by counting ticket_passengers with current_status as CNF
4. WHEN vw_railway_revenue_analytics is queried, THE Database_Engine SHALL calculate cancelled_bookings by counting ticket_passengers with current_status as CAN
5. WHEN vw_railway_revenue_analytics is queried, THE Database_Engine SHALL calculate total_revenue by summing fare_component from all ticket_passengers
6. WHEN vw_railway_revenue_analytics is queried, THE Database_Engine SHALL calculate refund_amount by summing refund_amount from payment_transactions where payment_status contains REFUND
7. WHEN vw_railway_revenue_analytics is queried, THE Database_Engine SHALL calculate net_revenue as total_revenue minus refund_amount
8. WHEN vw_railway_revenue_analytics is queried, THE Database_Engine SHALL calculate occupancy_rate as confirmed_bookings divided by total_berths multiplied by 100
9. WHEN vw_railway_revenue_analytics is queried, THE Database_Engine SHALL calculate cancellation_rate as cancelled_bookings divided by total_bookings multiplied by 100

### Requirement 11: Database Indexing Strategy

**User Story:** As a database administrator, I want strategic B-Tree and composite indexes on high-read columns, so that query performance is optimized for production workloads.

#### Acceptance Criteria

1. THE Database_Engine SHALL create a B-Tree index on stations.station_code column
2. THE Database_Engine SHALL create a B-Tree index on trains.train_number column
3. THE Database_Engine SHALL create a composite index on train_route_stops (train_number, stop_sequence_number) columns
4. THE Database_Engine SHALL create a composite index on train_route_stops (station_code, departure_time) columns for station display board queries
5. THE Database_Engine SHALL create a composite index on berth_segment_locks (train_number, journey_date, berth_id, from_stop_seq, to_stop_seq) columns for availability queries
6. THE Database_Engine SHALL create a composite index on berth_segment_locks (lock_status, journey_date) columns for active booking queries
7. THE Database_Engine SHALL create a B-Tree index on pnr_bookings.pnr_number column
8. THE Database_Engine SHALL create a composite index on pnr_bookings (train_number, journey_date, class_code) columns for availability calculation
9. THE Database_Engine SHALL create a composite index on ticket_passengers (pnr_number, current_status) columns
10. THE Database_Engine SHALL create a composite index on ticket_passengers (train_number, journey_date, class_code, current_status, rac_or_wl_number) columns for promotion trigger queries
11. THE Database_Engine SHALL create a B-Tree index on payment_transactions.pnr_number column
12. THE Database_Engine SHALL create a B-Tree index on waitlist_promotion_audit_log.event_timestamp column for audit queries

### Requirement 12: Seed Data Population

**User Story:** As a system tester, I want realistic seed data with major Indian railway stations, popular trains, and sample bookings, so that I can demonstrate and test all system features.

#### Acceptance Criteria

1. THE Database_Engine SHALL insert at least 8 station records including SBC (KSR Bengaluru), MYS (Mysuru Jn), MAS (MGR Chennai Central), YPR (Yesvantpur), NDLS (New Delhi), CSMT (Mumbai CSMT), BCT (Mumbai Central), HWH (Howrah Jn) with realistic latitude, longitude, and platform counts
2. THE Database_Engine SHALL insert at least 4 train records including 20607 (MAS-MYS Vande Bharat), 12627 (Karnataka Express), 12028 (SBC-MAS Shatabdi), 22691 (Bengaluru Rajdhani) with appropriate train_type and is_dynamic_fare_enabled flags
3. THE Database_Engine SHALL insert route stop records for each train with realistic distance_from_origin_km, arrival_time, departure_time, and halt_minutes
4. THE Database_Engine SHALL insert coach records for each train with appropriate class_code distribution (1A, 2A, 3A, SL, CC) and coach_designator values
5. THE Database_Engine SHALL insert berth inventory records for each coach with realistic berth_number, berth_type distribution (LB, MB, UB, SL, SU for sleeper classes and WS, MS, AS for chair car classes)
6. THE Database_Engine SHALL insert at least 15 passenger user records with varied age groups, gender distribution, and concession_type values
7. THE Database_Engine SHALL insert fare rule records covering all combinations of train_type and class_code with realistic base_rate_per_km, reservation_charge, and surcharge values
8. THE Database_Engine SHALL insert at least 10 sample PNR booking records with mix of confirmed, RAC, and waitlisted statuses for different journey dates
9. THE Database_Engine SHALL insert ticket passenger records corresponding to PNR bookings with realistic passenger names, ages, and berth allocations
10. THE Database_Engine SHALL insert berth segment lock records for confirmed passengers showing realistic segment-wise berth occupancy

### Requirement 13: ER Diagram Visualization

**User Story:** As a database designer, I want a complete ER diagram showing all 12 entities with attributes, primary keys, foreign keys, and cardinalities, so that the database schema is visually documented.

#### Acceptance Criteria

1. THE RailCore_System SHALL provide an ER diagram in Mermaid.js format showing all 12 tables
2. THE ER_Diagram SHALL display primary key attributes with PK notation for each entity
3. THE ER_Diagram SHALL display all foreign key relationships with appropriate cardinality notation (1:1, 1:N, M:N)
4. THE ER_Diagram SHALL display key attributes for each entity including data types
5. THE ER_Diagram SHALL use clear entity naming and relationship labels for readability

### Requirement 14: Interactive Web Dashboard

**User Story:** As a railway system user, I want an interactive web dashboard with train search, booking simulation, cancellation visualizer, and database inspector, so that I can interact with all system features through a user interface.

#### Acceptance Criteria

1. THE RailCore_System SHALL provide an HTML dashboard using Tailwind CSS and Vanilla JavaScript
2. THE Dashboard SHALL include a train search interface displaying segment-wise availability matrix with CNF, RAC, WL counts and dynamic surge pricing badge
3. THE Dashboard SHALL include a PNR booking simulator that demonstrates automatic Lower Berth allocation for passengers aged 60 or above and females aged 45 or above
4. THE Dashboard SHALL include a one-click cancellation interface with live trigger execution visualizer that animates RAC to CNF and WL to RAC promotions
5. THE Dashboard SHALL display waitlist promotion audit log entries after each simulated cancellation
6. THE Dashboard SHALL include an admin database inspector tab with table record viewer, analytical views output display, and raw SQL execution console
7. THE Dashboard SHALL use responsive design principles for mobile and desktop viewports
8. THE Dashboard SHALL implement client-side validation for booking form inputs
9. THE Dashboard SHALL display loading indicators during simulated database operations

### Requirement 15: Data Integrity Constraints

**User Story:** As a database administrator, I want CHECK constraints and composite keys enforcing business rules, so that invalid data cannot be inserted into the database.

#### Acceptance Criteria

1. THE Database_Engine SHALL enforce CHECK constraint on stations.num_platforms to ensure value is greater than 0
2. THE Database_Engine SHALL enforce CHECK constraint on trains.running_days_bitmask to ensure length is exactly 7 characters
3. THE Database_Engine SHALL enforce CHECK constraint on train_route_stops.stop_sequence_number to ensure value is greater than 0
4. THE Database_Engine SHALL enforce CHECK constraint on train_route_stops.halt_minutes to ensure value is greater than or equal to 0
5. THE Database_Engine SHALL enforce CHECK constraint on train_coaches.total_berths to ensure value is greater than 0
6. THE Database_Engine SHALL enforce CHECK constraint on passengers_users.age derived from dob to ensure value is greater than 0 and less than 120
7. THE Database_Engine SHALL enforce CHECK constraint on fare_rules.base_rate_per_km to ensure value is greater than 0
8. THE Database_Engine SHALL enforce CHECK constraint on pnr_bookings.from_stop_seq to ensure value is less than to_stop_seq
9. THE Database_Engine SHALL enforce CHECK constraint on ticket_passengers.age to ensure value is greater than 0 and less than 120
10. THE Database_Engine SHALL enforce CHECK constraint on berth_segment_locks.from_stop_seq to ensure value is less than to_stop_seq
11. THE Database_Engine SHALL enforce CHECK constraint on payment_transactions.amount_charged to ensure value is greater than 0
12. THE Database_Engine SHALL enforce UNIQUE constraint on train_route_stops (train_number, stop_sequence_number) columns

### Requirement 16: Multi-Segment Berth Reuse

**User Story:** As a railway revenue manager, I want the same berth to be allocated to different passengers for non-overlapping journey segments, so that berth utilization and revenue are maximized.

#### Acceptance Criteria

1. WHEN sp_book_ticket_with_acid searches for available berths, THE Database_Engine SHALL identify berths where segment locks do not overlap with the requested from_stop_seq and to_stop_seq range
2. WHEN a berth has a segment lock from stop sequence 1 to 5, THE Database_Engine SHALL allow new booking allocation for the same berth from stop sequence 6 to 10
3. WHEN a berth has a segment lock from stop sequence 3 to 8, THE Database_Engine SHALL allow new booking allocation for the same berth from stop sequence 1 to 2
4. WHEN multiple non-overlapping segment locks exist for a berth, THE Database_Engine SHALL store each lock as a separate record in berth_segment_locks table with unique ticket_passenger_id
5. WHEN calculating seat availability, THE Database_Engine SHALL count a berth as available for a segment only when no overlapping BOOKED lock exists for that specific segment

### Requirement 17: Concurrency Control for Tatkal Booking

**User Story:** As a passenger booking Tatkal tickets, I want my booking to be processed with proper locking mechanisms, so that double booking does not occur during high-concurrency rush periods.

#### Acceptance Criteria

1. WHEN sp_book_ticket_with_acid is invoked with quota_type as Tatkal, THE Database_Engine SHALL use SERIALIZABLE transaction isolation level
2. WHEN sp_book_ticket_with_acid queries berth_segment_locks table, THE Database_Engine SHALL use SELECT FOR UPDATE clause to acquire row-level exclusive locks
3. WHEN multiple concurrent sp_book_ticket_with_acid invocations attempt to book the same berth, THE Database_Engine SHALL process one transaction at a time and make others wait for lock release
4. WHEN a transaction holds a lock on berth_segment_locks rows, THE Database_Engine SHALL prevent other transactions from reading or modifying those rows until commit or rollback
5. WHEN sp_book_ticket_with_acid commits a transaction, THE Database_Engine SHALL release all acquired locks and allow next waiting transaction to proceed

### Requirement 18: Clerkage Deduction on Cancellation

**User Story:** As a railway administrator, I want administrative charges deducted from refund amounts, so that cancellation processing costs are recovered.

#### Acceptance Criteria

1. WHEN trg_auto_promote_on_cancellation calculates refund amount, THE Database_Engine SHALL deduct clerkage charge based on time difference between booking_timestamp and cancellation timestamp
2. WHEN cancellation occurs more than 48 hours before journey_date, THE Database_Engine SHALL deduct clerkage charge of 10% of fare_component
3. WHEN cancellation occurs between 12 and 48 hours before journey_date, THE Database_Engine SHALL deduct clerkage charge of 25% of fare_component
4. WHEN cancellation occurs less than 12 hours before journey_date, THE Database_Engine SHALL deduct clerkage charge of 50% of fare_component
5. THE Database_Engine SHALL update payment_transactions table with calculated refund_amount after clerkage deduction

### Requirement 19: Senior Citizen and Ladies Quota Priority

**User Story:** As a senior citizen or female passenger, I want automatic priority for lower berth allocation, so that my comfort and accessibility needs are met.

#### Acceptance Criteria

1. WHEN sp_book_ticket_with_acid processes a passenger with age greater than or equal to 60, THE Database_Engine SHALL prioritize berths with is_senior_citizen_quota flag set to TRUE
2. WHEN sp_book_ticket_with_acid processes a female passenger, THE Database_Engine SHALL prioritize berths with is_ladies_quota flag set to TRUE
3. WHEN sp_book_ticket_with_acid processes a passenger with age greater than or equal to 60 OR female with age greater than or equal to 45, THE Database_Engine SHALL prioritize berths with berth_type as LB (Lower Berth)
4. WHEN prioritized berths are not available, THE Database_Engine SHALL allocate from general quota berths with preference still given to Lower Berth type

### Requirement 20: Payment Gateway Integration Schema

**User Story:** As a passenger making payment, I want my transaction details recorded with gateway reference and status tracking, so that payment reconciliation and refunds are traceable.

#### Acceptance Criteria

1. WHEN sp_book_ticket_with_acid completes berth allocation, THE Database_Engine SHALL insert a record in payment_transactions table with txn_timestamp, payment_method, amount_charged, and payment_status as SUCCESS
2. THE Database_Engine SHALL store payment_gateway_ref received from external payment gateway in payment_transactions table
3. WHEN a refund is processed, THE Database_Engine SHALL update the corresponding payment_transactions record with refund_amount and change payment_status to REFUNDED or PARTIAL_REFUND
4. THE Database_Engine SHALL maintain payment transaction history for all PNR bookings without deletion
5. WHEN payment fails during booking, THE Database_Engine SHALL record payment_status as FAILED and rollback the booking transaction

### Requirement 21: Chart Preparation Booking Lock

**User Story:** As a railway administrator, I want to prevent new bookings after chart preparation, so that final passenger lists are not modified after distribution to coaches.

#### Acceptance Criteria

1. WHEN sp_prepare_reservation_chart updates chart_prepared to TRUE for a PNR booking, THE Database_Engine SHALL prevent any modifications to ticket_passengers for that PNR
2. WHEN sp_book_ticket_with_acid is invoked for a train and journey_date where chart_prepared is TRUE, THE Database_Engine SHALL reject the booking with error message indicating chart already prepared
3. THE Database_Engine SHALL allow read-only queries on PNR bookings after chart preparation
4. THE Database_Engine SHALL allow cancellations to be processed after chart preparation but without triggering auto-promotion

### Requirement 22: Audit Trail for Waitlist Promotions

**User Story:** As a railway administrator, I want complete audit trail of all waitlist promotions, so that passenger status changes can be traced for dispute resolution.

#### Acceptance Criteria

1. WHEN trg_auto_promote_on_cancellation promotes a passenger from RAC to CNF, THE Database_Engine SHALL insert a record in waitlist_promotion_audit_log with all relevant details
2. WHEN trg_auto_promote_on_cancellation promotes a passenger from WL to RAC, THE Database_Engine SHALL insert a record in waitlist_promotion_audit_log with all relevant details
3. THE audit log record SHALL include event_timestamp, train_number, journey_date, cancelled_pnr, cancelled_passenger_id, freed_coach, freed_berth_number, promoted_pnr, promoted_passenger_id, previous_status, and new_status
4. THE Database_Engine SHALL maintain all audit log records indefinitely without deletion
5. THE Database_Engine SHALL provide query interface to retrieve audit logs filtered by train_number, journey_date, or PNR number

### Requirement 23: Running Days Validation

**User Story:** As a booking system, I want to validate that trains operate on the requested journey date, so that bookings are not accepted for non-operational days.

#### Acceptance Criteria

1. WHEN sp_book_ticket_with_acid is invoked, THE Database_Engine SHALL extract day of week from journey_date parameter
2. WHEN day of week is extracted, THE Database_Engine SHALL check the corresponding bit position in running_days_bitmask from trains table
3. WHEN the bit at the calculated position is 0, THE Database_Engine SHALL reject the booking with error message indicating train does not operate on the requested day
4. WHEN the bit at the calculated position is 1, THE Database_Engine SHALL proceed with booking validation
5. THE running_days_bitmask SHALL use format where position 0 represents Sunday through position 6 representing Saturday

### Requirement 24: Gender-Specific Coach Allocation

**User Story:** As a female passenger, I want allocation in ladies coach when available, so that I have access to designated safe travel spaces.

#### Acceptance Criteria

1. WHEN sp_book_ticket_with_acid processes a female passenger, THE Database_Engine SHALL first search for available berths in coaches with is_ladies_quota flag set to TRUE
2. WHEN ladies quota berths are available, THE Database_Engine SHALL allocate berth from ladies coach
3. WHEN ladies quota berths are fully occupied, THE Database_Engine SHALL allocate berth from general quota coaches
4. THE Database_Engine SHALL not allocate male passengers to berths with is_ladies_quota flag set to TRUE

### Requirement 25: Distance-Based Fare Calculation Accuracy

**User Story:** As a passenger, I want fare calculated accurately based on actual journey distance, so that I pay the correct amount for my specific route segment.

#### Acceptance Criteria

1. WHEN fn_calculate_dynamic_fare calculates journey distance, THE Database_Engine SHALL sum the distance_from_origin_km differences between consecutive stops from from_stop_seq to to_stop_seq
2. WHEN a journey spans from stop sequence 2 to stop sequence 5, THE Database_Engine SHALL calculate distance as (distance at stop 5 minus distance at stop 2)
3. WHEN distance is calculated, THE Database_Engine SHALL multiply distance by base_rate_per_km from fare_rules table to get base fare amount
4. THE Database_Engine SHALL round calculated fare to 2 decimal places
5. WHEN distance calculation results in negative value, THE Database_Engine SHALL return error indicating invalid stop sequence order
