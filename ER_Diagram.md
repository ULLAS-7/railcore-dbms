# RailCore Database - ER Diagram (Mermaid.js)

\\\mermaid
erDiagram
    STATIONS ||--o{ TRAIN_ROUTE_STOPS : "has stops at"
    STATIONS ||--o{ PNR_BOOKINGS : "boarding from"
    STATIONS ||--o{ PNR_BOOKINGS : "destination to"
    
    TRAINS ||--o{ TRAIN_ROUTE_STOPS : "follows route"
    TRAINS ||--o{ TRAIN_COACHES : "has coaches"
    TRAINS ||--o{ PNR_BOOKINGS : "booked on"
    TRAINS ||--o{ BERTH_SEGMENT_LOCKS : "locks berths"
    
    TRAIN_COACHES ||--o{ BERTHS_INVENTORY : "contains berths"
    
    BERTHS_INVENTORY ||--o{ BERTH_SEGMENT_LOCKS : "locked by"
    
    PASSENGERS_USERS ||--o{ PNR_BOOKINGS : "makes booking"
    
    PNR_BOOKINGS ||--o{ TICKET_PASSENGERS : "includes passengers"
    PNR_BOOKINGS ||--o{ PAYMENT_TRANSACTIONS : "payment for"
    
    TICKET_PASSENGERS ||--o{ BERTH_SEGMENT_LOCKS : "occupies segment"
    TICKET_PASSENGERS ||--o{ WAITLIST_PROMOTION_AUDIT_LOG : "promotion history"
    
    FARE_RULES ||--o{ TRAINS : "applies to"
    
    STATIONS {
        VARCHAR station_code PK
        VARCHAR station_name
        VARCHAR railway_zone
        VARCHAR city
        VARCHAR state
        INTEGER num_platforms
        DECIMAL latitude
        DECIMAL longitude
    }
    
    TRAINS {
        INTEGER train_number PK
        VARCHAR train_name
        VARCHAR train_type
        CHAR running_days_bitmask
        BOOLEAN is_dynamic_fare_enabled
        DECIMAL base_speed_kmph
    }
    
    TRAIN_ROUTE_STOPS {
        SERIAL route_stop_id PK
        INTEGER train_number FK
        VARCHAR station_code FK
        INTEGER stop_sequence_number
        TIME arrival_time
        TIME departure_time
        INTEGER halt_minutes
        DECIMAL distance_from_origin_km
        INTEGER day_of_journey
        INTEGER platform_number
    }
    
    TRAIN_COACHES {
        SERIAL coach_id PK
        INTEGER train_number FK
        INTEGER coach_position
        VARCHAR coach_designator
        VARCHAR class_code
        INTEGER total_berths
    }
    
    BERTHS_INVENTORY {
        SERIAL berth_id PK
        INTEGER coach_id FK
        VARCHAR berth_number
        VARCHAR berth_type
        BOOLEAN is_senior_citizen_quota
        BOOLEAN is_ladies_quota
    }
    
    PASSENGERS_USERS {
        SERIAL user_id PK
        VARCHAR full_name
        VARCHAR email UK
        VARCHAR phone UK
        DATE dob
        VARCHAR gender
        BOOLEAN kyc_verified
        VARCHAR concession_type
        TIMESTAMP created_at
    }
    
    FARE_RULES {
        SERIAL rule_id PK
        VARCHAR train_type
        VARCHAR class_code
        DECIMAL base_rate_per_km
        DECIMAL reservation_charge
        DECIMAL superfast_surcharge
        DECIMAL tatkal_surcharge_pct
        DECIMAL gst_pct
    }
    
    PNR_BOOKINGS {
        CHAR pnr_number PK
        INTEGER user_id FK
        INTEGER train_number FK
        DATE journey_date
        VARCHAR boarding_station FK
        VARCHAR destination_station FK
        INTEGER from_stop_seq
        INTEGER to_stop_seq
        VARCHAR class_code
        VARCHAR quota_type
        TIMESTAMP booking_timestamp
        VARCHAR overall_status
        DECIMAL total_fare_paid
        BOOLEAN chart_prepared
    }
    
    TICKET_PASSENGERS {
        SERIAL ticket_passenger_id PK
        CHAR pnr_number FK
        VARCHAR passenger_name
        INTEGER age
        VARCHAR gender
        VARCHAR berth_preference
        VARCHAR booking_status
        VARCHAR current_status
        VARCHAR allocated_coach
        VARCHAR allocated_berth_number
        VARCHAR allocated_berth_type
        INTEGER rac_or_wl_number
        DECIMAL fare_component
    }
    
    BERTH_SEGMENT_LOCKS {
        SERIAL lock_id PK
        INTEGER train_number FK
        DATE journey_date
        INTEGER berth_id FK
        INTEGER from_stop_seq
        INTEGER to_stop_seq
        INTEGER ticket_passenger_id FK
        VARCHAR lock_status
    }
    
    PAYMENT_TRANSACTIONS {
        SERIAL txn_id PK
        CHAR pnr_number FK
        VARCHAR payment_gateway_ref
        VARCHAR payment_method
        DECIMAL amount_charged
        DECIMAL refund_amount
        VARCHAR payment_status
        TIMESTAMP txn_timestamp
    }
    
    WAITLIST_PROMOTION_AUDIT_LOG {
        SERIAL audit_id PK
        TIMESTAMP event_timestamp
        INTEGER train_number
        DATE journey_date
        CHAR cancelled_pnr
        INTEGER cancelled_passenger_id
        VARCHAR freed_coach
        VARCHAR freed_berth_number
        CHAR promoted_pnr
        INTEGER promoted_passenger_id
        VARCHAR previous_status
        VARCHAR new_status
        BOOLEAN refund_processed
    }
\\\

## Entity Descriptions

### Core Entities
- **STATIONS**: Railway stations with location and platform information
- **TRAINS**: Train services with operational parameters
- **TRAIN_ROUTE_STOPS**: Sequential stops in a train's journey with timing and distance
- **TRAIN_COACHES**: Physical coaches attached to trains with class designation
- **BERTHS_INVENTORY**: Individual seats/berths within coaches

### Booking Entities  
- **PASSENGERS_USERS**: Registered users with KYC and concession details
- **PNR_BOOKINGS**: Passenger Name Record - main booking entity
- **TICKET_PASSENGERS**: Individual passengers within a PNR booking
- **BERTH_SEGMENT_LOCKS**: Critical for multi-segment berth reuse (same berth, different segments)

### Financial & Audit
- **FARE_RULES**: Pricing rules per train type and class
- **PAYMENT_TRANSACTIONS**: Payment and refund tracking
- **WAITLIST_PROMOTION_AUDIT_LOG**: Complete audit trail of RAC/WL promotions

## Key Relationships

### 1:N Relationships
- One TRAIN has many TRAIN_ROUTE_STOPS
- One TRAIN has many TRAIN_COACHES
- One COACH contains many BERTHS
- One USER makes many PNR_BOOKINGS
- One PNR has many TICKET_PASSENGERS

### M:N via Junction
- BERTHS to JOURNEY_SEGMENTS via BERTH_SEGMENT_LOCKS (enables multi-leg reuse)

## Cardinality Notes
- ||--o{ : One to Many (mandatory on left, optional on right)
- PK: Primary Key
- FK: Foreign Key
- UK: Unique Key
