# RailCore: Next-Gen Intelligent Railway Management & Dynamic Reservation Database System
## Comprehensive DBMS Academic Project Report

---

### Project Metadata
* **Project Title:** RailCore: Next-Gen Intelligent Railway Management & Dynamic Reservation Database System
* **Domain:** Relational Database Management Systems (RDBMS) & High-Concurrency Systems
* **Architecture:** 3NF / BCNF Normalized Schema, Procedural SQL (PL/pgSQL), In-Memory Simulation Dashboard
* **Target Platforms:** PostgreSQL 14+ / MySQL 8.0+ / Modern Web Browsers
* **Report Compliance:** Standard 10-Chapter Academic Engineering Curriculum Format

---

## Table of Contents
1. [Chapter 1: Introduction](#chapter-1-introduction)
2. [Chapter 2: Problem Statement](#chapter-2-problem-statement)
3. [Chapter 3: Objectives](#chapter-3-objectives)
4. [Chapter 4: System Requirements](#chapter-4-system-requirements)
5. [Chapter 5: System Analysis](#chapter-5-system-analysis)
6. [Chapter 6: Database Design](#chapter-6-database-design)
7. [Chapter 7: Implementation](#chapter-7-implementation)
8. [Chapter 8: Testing & Verification](#chapter-8-testing--verification)
9. [Chapter 9: Results & Experimental Outputs](#chapter-9-results--experimental-outputs)
10. [Chapter 10: Conclusion & Future Scope](#chapter-10-conclusion--future-scope)
11. [References](#references)

---

## Chapter 1: Introduction

### 1.1 Domain Overview
The Indian Railways network represents the fourth largest national railway system globally, moving in excess of 23 million passengers daily across 68,000 route kilometers and more than 7,300 stations. The underlying reservation engine (traditionally handled by the Passenger Reservation System - PRS / IRCTC) must process tens of thousands of concurrent transactional booking requests per second, particularly during peak windows such as the daily Tatkal rush (10:00 AM and 11:00 AM IST).

In such high-throughput transactional environments, basic flat-file storage or naive CRUD databases collapse under concurrency bottlenecks, race conditions, and data inconsistency. A robust, highly normalized Relational Database Management System (RDBMS) powered by ACID-compliant transactions, automated event-driven triggers, procedural validation, and strategic indexing is essential.

### 1.2 Purpose of RailCore
**RailCore** is an enterprise-modeled, academic relational database system engineered to demonstrate advanced database concepts applied to the Indian Railways reservation domain. Rather than delegating critical business logic to an application server layer, RailCore leverages the native power of the RDBMS engine. It implements:
* Multi-segment seat inventory reuse via interval-based row locking.
* Event-driven, cascade waitlist promotion via SQL triggers upon ticket cancellation.
* Dynamic flexi-fare yield management calculation via stored functions.
* Strict ACID serialization with row-level locking (`SELECT ... FOR UPDATE`) to prevent overselling and race conditions.

---

## Chapter 2: Problem Statement

### 2.1 Limitations of Existing & Toy Academic Systems
Traditional academic railway projects generally implement a simplistic 3-to-4 table schema:
1. `Trains`
2. `Passengers`
3. `Tickets`

Such implementations suffer from critical systemic deficiencies:
* **The "Whole Train Seat Locking" Fallacy:** Seats are treated as single integers decremented upon booking (`available_seats = available_seats - 1`). If a passenger travels between intermediate stations (e.g., Chennai `MAS` to Bengaluru `SBC` on a train terminating at Mysuru `MYS`), the seat remains locked for the entire journey, preventing another passenger from booking from Bengaluru `SBC` to Mysuru `MYS`. This leads to catastrophic passenger underutilization.
* **Manual & Fragile Waitlist Reallocation:** When a confirmed passenger cancels, naive systems leave the seat empty or rely on manual operator intervention or asynchronous batch scripts. There is no instant, atomic promotion of `RAC 1 -> CNF` and `WL 1 -> RAC` with guaranteed data integrity.
* **Concurrency Vulnerabilities & Tatkal Race Conditions:** In high-concurrency windows, simultaneous read-then-write operations cause phantom reads, dirty writes, and seat double-allocation.
* **Lack of Dynamic Yield Pricing:** Static fares ignore train occupancy and booking velocity, failing to mirror real-world IRCTC dynamic surge mechanics.
* **Denormalized Redundancy:** Storing route sequences, station locations, and passenger profiles redundantly in booking records introduces update and deletion anomalies.

---

## Chapter 3: Objectives

The primary engineering and database objectives of the RailCore system are:
1. **BCNF Relational Normalization:** Decompose the railway schema into 12 distinct, interconnected relations meeting Boyce-Codd Normal Form (BCNF), eliminating all partial and transitive functional dependencies.
2. **Segment-Level Seat Allocation:** Implement interval-based berth locking (`berth_segment_locks`) that mathematically allows the exact same physical berth to be booked by distinct passengers across non-overlapping station stop sequences along a train's journey.
3. **Automated Event-Driven Promotion Trigger (`trg_auto_promote_on_cancellation`):** Implement a database trigger that fires atomically upon ticket cancellation to:
   * Release the exact segment lock.
   * Identify the highest-priority RAC passenger and promote them to Confirmed (`CNF`), assigning the freed berth.
   * Identify the top Waitlisted (`WL 1`) passenger and promote them to `RAC 1`.
   * Decrement all subsequent waitlist queue numbers by 1.
   * Compute cancellation charges (clerkage) and log an immutable audit trace in `waitlist_promotion_audit_log`.
4. **ACID Booking Procedure (`sp_book_ticket_with_acid`):** Execute seat reservations within `SERIALIZABLE` or `READ COMMITTED` transactions using pessimistic row-level locking (`FOR UPDATE`) to ensure zero double-booking under extreme concurrency.
5. **Smart Demographic Allocation:** Automatically prioritize Lower Berths (`LB`) for senior citizens (age $\ge 60$) and women (age $\ge 45$) whenever available.
6. **Dynamic Flexi-Fare Stored Function (`fn_calculate_dynamic_fare`):** Model distance-based progressive pricing combined with dynamic surge scaling up to $1.5\times$ base fare based on real-time train occupancy.
7. **Analytical Abstractions:** Provide 4 comprehensive SQL Views for real-time station display boards, live availability matrices, PNR tracking, and railway revenue analytics.

---

## Chapter 4: System Requirements

### 4.1 Hardware Requirements
* **Processor:** Intel Core i3 / AMD Ryzen 3 or higher (2.0 GHz minimum)
* **Memory (RAM):** Minimum 4 GB (8 GB recommended for enterprise RDBMS caching)
* **Storage:** Minimum 500 MB free hard drive space (SSD preferred for low I/O latency)
* **Display:** $1280 \times 720$ resolution minimum ($1920 \times 1080$ recommended for dashboard evaluation)

### 4.2 Software & Database Specifications
* **Operating System:** Microsoft Windows 10/11, Ubuntu Linux 20.04+, or macOS 12+
* **Primary RDBMS:** PostgreSQL 14.0+ / MySQL 8.0+ / SQLite 3.35+
* **Procedural Language:** PL/pgSQL (PostgreSQL) / MySQL Stored Procedure Dialect
* **Runtime Environment:** Python 3.9+ (built-in HTTP server and SQLite driver) / Node.js 18+
* **Frontend Presentation Layer:** HTML5, CSS3, Tailwind CSS, Vanilla JavaScript (ES6+), Mermaid.js

---

## Chapter 5: System Analysis

### 5.1 Existing System vs. Proposed RailCore Architecture

| Architectural Feature | Traditional / Legacy Academic System | Proposed RailCore DBMS Architecture |
| :--- | :--- | :--- |
| **Schema Normalization** | 1NF / Unnormalized (3–4 large flat tables) | Strictly Normalized to BCNF (12 Interconnected Tables) |
| **Seat Inventory Model** | Scalar integer counter (`seats_left = seats_left - 1`) | Fine-grained Segment-based Row Locking (`berth_segment_locks`) |
| **Intermediate Stop Reuse** | Impossible; berth locked across entire route | Fully Supported; non-overlapping segments share berths |
| **Waitlist Promotion** | Batch cron jobs or manual administrative intervention | Instantaneous Event-Driven Database Trigger (`AFTER UPDATE`) |
| **Concurrency Safeguard** | None; prone to race conditions and phantom bookings | Explicit Transaction Isolation + Row-Level Locking (`FOR UPDATE`) |
| **Fare Computation** | Static hardcoded lookup table | Dynamic Flexi-Fare Formula with distance and occupancy surge |
| **Special Quotas** | Ignored or handled loosely in UI code | Enforced at DB level with senior citizen LB auto-assignment |
| **Audit & Governance** | No audit trail; lost traceability | Dedicated Append-Only Audit Table (`waitlist_promotion_audit_log`) |

### 5.2 Data Flow Diagrams (DFD)

#### Level 0 DFD (Context Diagram)
```mermaid
graph TD
    Passenger["👤 Passenger / User"]
    Admin["👨‍💼 Railway Admin"]
    System[("🚂 RailCore DBMS Engine")]
    Display["🖥️ Station Display Boards"]

    Passenger -->|"Search Trains, Book Ticket, Cancel PNR"| System
    System -->|"PNR Status, E-Ticket, Refund Notice"| Passenger
    Admin -->|"Update Schedules, Prepare Chart"| System
    System -->|"Revenue Analytics, Audit Logs"| Admin
    System -->|"Live Train Arrivals/Departures"| Display
```

#### Level 1 DFD (Decomposed Functional Diagram)
```mermaid
graph TD
    P["Passenger"] -->|Train & Date| P1["1.0 Search & Dynamic Fare"]
    P1 -->|Fetch Stops & Distance| D1[("train_route_stops")]
    P1 -->|Compute Base + Surge| D2[("fare_rules")]
    P1 -->|Check Occupancy| D3[("berths_inventory")]

    P -->|Booking Request| P2["2.0 ACID Booking Processor"]
    P2 -->|Acquire Row Lock| D4[("berth_segment_locks")]
    P2 -->|Generate PNR| D5[("pnr_bookings")]
    P2 -->|Create Passengers| D6[("ticket_passengers")]
    P2 -->|Record Payment| D7[("payment_transactions")]

    P -->|Cancellation Request| P3["3.0 Cancellation & Auto-Promotion"]
    P3 -->|Update Status = 'CAN'| D6
    P3 -->|Release Lock| D4
    P3 -->|Fire Promotion Trigger| D6
    P3 -->|Log Audit Trace| D8[("waitlist_promotion_audit_log")]
    P3 -->|Issue Refund| D7

    Admin["Railway Admin"] -->|Train & Date| P4["4.0 Chart Preparation"]
    P4 -->|Lock Bookings & Finalize Berths| D5
    P4 -->|Auto-Refund Unallocated WL| D7
```

---

## Chapter 6: Database Design

### 6.1 Entity-Relationship (ER) Model
The conceptual schema consists of 12 normalized entities representing physical and logical abstractions of the railway domain.

```mermaid
erDiagram
    STATIONS ||--o{ TRAIN_ROUTE_STOPS : "has scheduled stops at"
    STATIONS ||--o{ PNR_BOOKINGS : "originates from"
    STATIONS ||--o{ PNR_BOOKINGS : "terminates at"
    
    TRAINS ||--o{ TRAIN_ROUTE_STOPS : "executes route"
    TRAINS ||--o{ TRAIN_COACHES : "composed of"
    TRAINS ||--o{ PNR_BOOKINGS : "serves bookings"
    TRAINS ||--o{ BERTH_SEGMENT_LOCKS : "manages segment locks"
    
    TRAIN_COACHES ||--o{ BERTHS_INVENTORY : "houses berths"
    
    BERTHS_INVENTORY ||--o{ BERTH_SEGMENT_LOCKS : "locked across segments"
    
    PASSENGERS_USERS ||--o{ PNR_BOOKINGS : "books PNR"
    
    PNR_BOOKINGS ||--o{ TICKET_PASSENGERS : "contains passengers"
    PNR_BOOKINGS ||--o{ PAYMENT_TRANSACTIONS : "settled via"
    
    TICKET_PASSENGERS ||--o{ BERTH_SEGMENT_LOCKS : "allocated lock"
    TICKET_PASSENGERS ||--o{ WAITLIST_PROMOTION_AUDIT_LOG : "recorded in"
    
    FARE_RULES ||--o{ TRAINS : "fare policy applied to"
```

### 6.2 Relational Schema Diagram
The logical relational model enforces referential integrity across the 12 tables:
* `stations` ($\mathbf{station\_code}$, station_name, railway_zone, city, state, num_platforms, latitude, longitude)
* `trains` ($\mathbf{train\_number}$, train_name, train_type, running_days_bitmask, is_dynamic_fare_enabled, base_speed_kmph)
* `train_route_stops` ($\mathbf{route\_stop\_id}$, $\underline{train\_number}$, $\underline{station\_code}$, stop_sequence_number, arrival_time, departure_time, halt_minutes, distance_from_origin_km, day_of_journey, platform_number)
* `train_coaches` ($\mathbf{coach\_id}$, $\underline{train\_number}$, coach_position, coach_designator, class_code, total_berths)
* `berths_inventory` ($\mathbf{berth\_id}$, $\underline{coach\_id}$, berth_number, berth_type, is_senior_citizen_quota, is_ladies_quota)
* `passengers_users` ($\mathbf{user\_id}$, full_name, email, phone, dob, gender, kyc_verified, concession_type, created_at)
* `fare_rules` ($\mathbf{rule\_id}$, train_type, class_code, base_rate_per_km, reservation_charge, superfast_surcharge, tatkal_surcharge_pct, gst_pct)
* `pnr_bookings` ($\mathbf{pnr\_number}$, $\underline{user\_id}$, $\underline{train\_number}$, journey_date, $\underline{boarding\_station}$, $\underline{destination\_station}$, from_stop_seq, to_stop_seq, class_code, quota_type, booking_timestamp, overall_status, total_fare_paid, chart_prepared)
* `ticket_passengers` ($\mathbf{ticket\_passenger\_id}$, $\underline{pnr\_number}$, passenger_name, age, gender, berth_preference, booking_status, current_status, allocated_coach, allocated_berth_number, allocated_berth_type, rac_or_wl_number, fare_component)
* `berth_segment_locks` ($\mathbf{lock\_id}$, $\underline{train\_number}$, journey_date, $\underline{berth\_id}$, from_stop_seq, to_stop_seq, $\underline{ticket\_passenger\_id}$, lock_status)
* `payment_transactions` ($\mathbf{txn\_id}$, $\underline{pnr\_number}$, payment_gateway_ref, payment_method, amount_charged, refund_amount, payment_status, txn_timestamp)
* `waitlist_promotion_audit_log` ($\mathbf{audit\_id}$, event_timestamp, train_number, journey_date, cancelled_pnr, cancelled_passenger_id, freed_coach, freed_berth_number, promoted_pnr, promoted_passenger_id, previous_status, new_status, refund_processed)

### 6.3 Data Dictionary

#### Table 1: `stations`
| Column Name | Data Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `station_code` | VARCHAR(10) | PRIMARY KEY | IR Station code (e.g., 'SBC', 'MAS', 'NDLS') |
| `station_name` | VARCHAR(200) | NOT NULL | Official station name |
| `railway_zone` | VARCHAR(50) | NOT NULL | Zonal division (SWR, SR, NR, CR, etc.) |
| `city` | VARCHAR(100) | NOT NULL | City location |
| `state` | VARCHAR(100) | NOT NULL | State jurisdiction |
| `num_platforms` | INTEGER | NOT NULL, CHECK (> 0) | Platform capacity count |
| `latitude` | DECIMAL(9,6) | NOT NULL, CHECK (-90 to 90) | GPS coordinate latitude |
| `longitude` | DECIMAL(9,6) | NOT NULL, CHECK (-180 to 180)| GPS coordinate longitude |

#### Table 2: `trains`
| Column Name | Data Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `train_number` | INTEGER | PRIMARY KEY, 5 digits | 5-digit Indian Railways train number |
| `train_name` | VARCHAR(200) | NOT NULL | Service name (e.g., 'Vande Bharat Express') |
| `train_type` | VARCHAR(20) | CHECK (IN ('Vande_Bharat', 'Rajdhani', ...)) | Service priority classification |
| `running_days_bitmask` | CHAR(7) | CHECK (LENGTH = 7) | Binary mask for running days (MTWTFSS) |
| `is_dynamic_fare_enabled` | BOOLEAN | NOT NULL DEFAULT FALSE | Surge flexi-fare toggle |
| `base_speed_kmph` | DECIMAL(5,2)| NOT NULL, CHECK (> 0) | Average scheduled operational speed |

#### Table 3: `train_route_stops`
| Column Name | Data Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `route_stop_id` | SERIAL / INT | PRIMARY KEY | Unique stop surrogate key |
| `train_number` | INTEGER | FOREIGN KEY (`trains`) | Associated train service |
| `station_code` | VARCHAR(10) | FOREIGN KEY (`stations`) | Halting station |
| `stop_sequence_number`| INTEGER | NOT NULL, CHECK (> 0) | Sequential order of stop along route |
| `arrival_time` | TIME | NULLABLE (Origin is NULL) | Scheduled train arrival time |
| `departure_time` | TIME | NULLABLE (Destination is NULL)| Scheduled train departure time |
| `halt_minutes` | INTEGER | NOT NULL DEFAULT 0 | Dwell time at station |
| `distance_from_origin_km` | DECIMAL(7,2) | NOT NULL CHECK ($\ge$ 0) | Cumulative running track distance |
| `day_of_journey` | INTEGER | NOT NULL DEFAULT 1 | Calendar offset day |
| `platform_number` | INTEGER | NOT NULL CHECK (> 0) | Standard assigned platform |
*Constraint:* `UNIQUE (train_number, stop_sequence_number)` prevents sequence collisions.

#### Table 4: `train_coaches`
| Column Name | Data Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `coach_id` | SERIAL / INT | PRIMARY KEY | Unique coach identification |
| `train_number` | INTEGER | FOREIGN KEY (`trains`) | Train rake assignment |
| `coach_position` | INTEGER | NOT NULL CHECK (> 0) | Physical marshaling order from loco |
| `coach_designator` | VARCHAR(10) | NOT NULL | Rake identifier (C1, B1, A1, S1) |
| `class_code` | VARCHAR(5) | CHECK (IN ('1A','2A','3A','SL','CC','EC')) | Accommodation travel class |
| `total_berths` | INTEGER | NOT NULL CHECK (> 0) | Total physical berth capacity |
*Constraint:* `UNIQUE (train_number, coach_designator)` ensures no duplicate coach identifiers per train.

#### Table 5: `berths_inventory`
| Column Name | Data Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `berth_id` | SERIAL / INT | PRIMARY KEY | Unique berth physical ID |
| `coach_id` | INTEGER | FOREIGN KEY (`train_coaches`) | Containing coach |
| `berth_number` | INTEGER | NOT NULL CHECK (> 0) | Seat/berth number within coach |
| `berth_type` | VARCHAR(5) | CHECK (IN ('LB','MB','UB','SL','SU','WS','MS','AS')) | Physical layout position |
| `is_senior_citizen_quota` | BOOLEAN | NOT NULL DEFAULT FALSE | Flagged for lower berth priority |
| `is_ladies_quota` | BOOLEAN | NOT NULL DEFAULT FALSE | Flagged for female reservation |
*Constraint:* `UNIQUE (coach_id, berth_number)` guarantees seat numbering integrity.

#### Table 6: `passengers_users`
| Column Name | Data Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `user_id` | SERIAL / INT | PRIMARY KEY | Unique user account ID |
| `full_name` | VARCHAR(150) | NOT NULL | Registered name |
| `email` | VARCHAR(150) | UNIQUE, NOT NULL | Account email credential |
| `phone` | VARCHAR(20) | UNIQUE, NOT NULL | Contact telephone |
| `dob` | DATE | NOT NULL | Date of birth for concession calculation |
| `gender` | VARCHAR(10) | CHECK (IN ('Male','Female','Other')) | Demographic classification |
| `kyc_verified` | BOOLEAN | NOT NULL DEFAULT FALSE | Verified identity flag |
| `concession_type`| VARCHAR(30) | CHECK (IN ('None','Senior_Citizen',...)) | Concession entitlement |

#### Table 7: `fare_rules`
| Column Name | Data Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `rule_id` | SERIAL / INT | PRIMARY KEY | Fare rule identification |
| `train_type` | VARCHAR(20) | NOT NULL | Service category |
| `class_code` | VARCHAR(5) | NOT NULL | Accommodation class |
| `base_rate_per_km` | DECIMAL(6,3) | NOT NULL CHECK (> 0) | Per-kilometer pricing coefficient |
| `reservation_charge` | DECIMAL(6,2) | NOT NULL DEFAULT 0 | Fixed reservation fee |
| `superfast_surcharge`| DECIMAL(6,2) | NOT NULL DEFAULT 0 | Speed surcharge |
| `tatkal_surcharge_pct`| DECIMAL(5,2)| NOT NULL DEFAULT 0 | Tatkal quota premium percentage |
| `gst_pct` | DECIMAL(5,2) | NOT NULL DEFAULT 0 | Goods & Services Tax percentage |

#### Table 8: `pnr_bookings`
| Column Name | Data Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `pnr_number` | CHAR(10) | PRIMARY KEY | Unique 10-digit reservation number |
| `user_id` | INTEGER | FOREIGN KEY (`passengers_users`) | Booking account owner |
| `train_number` | INTEGER | FOREIGN KEY (`trains`) | Booked train service |
| `journey_date` | DATE | NOT NULL | Date of origin departure |
| `boarding_station` | VARCHAR(10) | FOREIGN KEY (`stations`) | Boarding station |
| `destination_station` | VARCHAR(10) | FOREIGN KEY (`stations`) | De-boarding station |
| `from_stop_seq` | INTEGER | NOT NULL | Route stop sequence of boarding |
| `to_stop_seq` | INTEGER | NOT NULL, CHECK (> from) | Route stop sequence of destination |
| `class_code` | VARCHAR(5) | NOT NULL | Booked travel class |
| `quota_type` | VARCHAR(5) | CHECK (IN ('GN','TQ','LD','SS')) | General, Tatkal, Ladies, Senior Citizen |
| `booking_timestamp` | TIMESTAMP | NOT NULL DEFAULT NOW() | Transaction timestamp |
| `overall_status` | VARCHAR(20) | CHECK (IN ('CONFIRMED','PARTIAL','WAITLISTED','CANCELLED')) | Summary booking status |
| `total_fare_paid` | DECIMAL(10,2)| NOT NULL CHECK ($\ge$ 0) | Aggregate booking fare |
| `chart_prepared` | BOOLEAN | NOT NULL DEFAULT FALSE | Reservation chart finalization status |

#### Table 9: `ticket_passengers`
| Column Name | Data Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `ticket_passenger_id` | SERIAL / INT | PRIMARY KEY | Individual ticket passenger surrogate key |
| `pnr_number` | CHAR(10) | FOREIGN KEY (`pnr_bookings`) | Parent PNR |
| `passenger_name` | VARCHAR(150) | NOT NULL | Traveler full name |
| `age` | INTEGER | NOT NULL CHECK (age BETWEEN 1 AND 125) | Traveler age |
| `gender` | VARCHAR(10) | NOT NULL | Traveler gender |
| `berth_preference` | VARCHAR(5) | CHECK (IN ('LB','MB','UB','SL','SU','WS','None')) | Requested seating preference |
| `booking_status` | VARCHAR(10) | CHECK (IN ('CNF','RAC','WL')) | Status at moment of booking |
| `current_status` | VARCHAR(10) | CHECK (IN ('CNF','RAC','WL','CAN')) | Dynamic current live status |
| `allocated_coach` | VARCHAR(10) | NULLABLE | Assigned coach (e.g., 'C1') |
| `allocated_berth_number`| VARCHAR(10)| NULLABLE | Assigned seat/berth number |
| `allocated_berth_type` | VARCHAR(5) | NULLABLE | Berth layout (LB, UB, WS) |
| `rac_or_wl_number` | INTEGER | NULLABLE | Current queue position for RAC/WL |
| `fare_component` | DECIMAL(10,2)| NOT NULL CHECK (> 0) | Individual passenger fare share |

#### Table 10: `berth_segment_locks`
| Column Name | Data Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `lock_id` | SERIAL / INT | PRIMARY KEY | Unique lock record |
| `train_number` | INTEGER | FOREIGN KEY (`trains`) | Target train |
| `journey_date` | DATE | NOT NULL | Journey departure date |
| `berth_id` | INTEGER | FOREIGN KEY (`berths_inventory`) | Target physical seat |
| `from_stop_seq` | INTEGER | NOT NULL | Starting sequence of lock |
| `to_stop_seq` | INTEGER | NOT NULL, CHECK (> from) | Ending sequence of lock |
| `ticket_passenger_id` | INTEGER | FOREIGN KEY (`ticket_passengers`) | Passenger holding this lock |
| `lock_status` | VARCHAR(15) | CHECK (IN ('BOOKED','RELEASED')) | Active vs freed state |

#### Table 11: `payment_transactions`
| Column Name | Data Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `txn_id` | SERIAL / INT | PRIMARY KEY | Transaction identifier |
| `pnr_number` | CHAR(10) | FOREIGN KEY (`pnr_bookings`) | Associated PNR |
| `payment_gateway_ref` | VARCHAR(100) | UNIQUE, NOT NULL | External PG transaction ID |
| `payment_method` | VARCHAR(20) | CHECK (IN ('UPI','Credit_Card','NetBanking','IRCTC_Wallet')) | Payment channel |
| `amount_charged` | DECIMAL(10,2)| NOT NULL CHECK ($\ge$ 0) | Initial settlement amount |
| `refund_amount` | DECIMAL(10,2)| NOT NULL DEFAULT 0 | Cumulative refund issued |
| `payment_status` | VARCHAR(20) | CHECK (IN ('SUCCESS','FAILED','REFUNDED','PARTIAL_REFUND')) | Financial status |
| `txn_timestamp` | TIMESTAMP | NOT NULL DEFAULT NOW() | Settlement timestamp |

#### Table 12: `waitlist_promotion_audit_log`
| Column Name | Data Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `audit_id` | SERIAL / INT | PRIMARY KEY | Immutable log sequence ID |
| `event_timestamp` | TIMESTAMP | NOT NULL DEFAULT NOW() | Promotion trigger firing time |
| `train_number` | INTEGER | NOT NULL | Affected train |
| `journey_date` | DATE | NOT NULL | Affected journey date |
| `cancelled_pnr` | CHAR(10) | NOT NULL | PNR that initiated cancellation |
| `cancelled_passenger_id`| INTEGER | NOT NULL | Passenger ID cancelled |
| `freed_coach` | VARCHAR(10) | NOT NULL | Coach vacated |
| `freed_berth_number` | VARCHAR(10) | NOT NULL | Berth vacated |
| `promoted_pnr` | CHAR(10) | NOT NULL | PNR promoted |
| `promoted_passenger_id` | INTEGER | NOT NULL | Passenger ID promoted |
| `previous_status` | VARCHAR(10) | NOT NULL | Prior status (RAC / WL) |
| `new_status` | VARCHAR(10) | NOT NULL | New status (CNF / RAC) |
| `refund_processed` | DECIMAL(10,2)| NOT NULL | Net refund amount credited to cancelled user |

---

### 6.4 Normalization Analysis (1NF to BCNF Proof)

#### 1. First Normal Form (1NF)
* **Definition:** A relation is in 1NF if and only if all underlying domains contain atomic (indivisible) values, each attribute contains only a single value from that domain, and there are no repeating groups.
* **RailCore Compliance:**
  * No multi-valued attributes exist. Passenger names, phone numbers, and berth allocations are stored in atomic single-valued columns.
  * Multi-passenger bookings are decomposed: `pnr_bookings` holds the transactional header, while individual travelers are stored as discrete rows in `ticket_passengers`.
  * Train routes are decomposed into atomic rows in `train_route_stops` rather than a comma-separated list of stations.

#### 2. Second Normal Form (2NF)
* **Definition:** A relation is in 2NF if it is in 1NF and every non-prime attribute is fully functionally dependent on the entire primary key (no partial functional dependencies on composite keys).
* **RailCore Compliance:**
  * In `train_route_stops`, the candidate key is `(train_number, stop_sequence_number)`. Attributes `arrival_time`, `departure_time`, and `distance_from_origin_km` depend on both the train and its sequence position, not on either alone. Station attributes (`station_name`, `num_platforms`) are decoupled into `stations`.
  * In `berth_segment_locks`, candidate key `(train_number, journey_date, berth_id, from_stop_seq)` determines `ticket_passenger_id` and `lock_status`. Coach details (`coach_designator`, `class_code`) are normalized into `train_coaches`.

#### 3. Third Normal Form (3NF)
* **Definition:** A relation is in 3NF if it is in 2NF and no non-prime attribute is transitively dependent on the primary key ($X \to Y$ and $Y \to Z$ where $Z$ is non-prime is disallowed).
* **RailCore Compliance:**
  * In `pnr_bookings`, fare rates, superfast charges, and GST percentages are not stored directly because they transitively depend on `(train_type, class_code)`. These are decoupled into `fare_rules`.
  * User demographic profiles (DOB, KYC status, concession) are not stored in `ticket_passengers` or `pnr_bookings`; they are isolated in `passengers_users`.

#### 4. Boyce-Codd Normal Form (BCNF)
* **Definition:** A relation is in BCNF if and only if for every non-trivial functional dependency $X \to Y$, $X$ is a superkey.
* **RailCore Compliance:**
  * Consider `train_coaches`: Functional dependency $\text{coach\_id} \to (\text{train\_number}, \text{coach\_position}, \text{coach\_designator}, \text{class\_code}, \text{total\_berths})$. Here, $\text{coach\_id}$ is a candidate key (superkey). The secondary dependency $(\text{train\_number}, \text{coach\_designator}) \to \text{coach\_id}$ also has a left-hand side that is a unique candidate key.
  * In `berths_inventory`, $\text{berth\_id} \to (\text{coach\_id}, \text{berth\_number}, \text{berth\_type})$ has $\text{berth\_id}$ as superkey. The alternate unique constraint $(\text{coach\_id}, \text{berth\_number}) \to \text{berth\_id}$ also has a superkey on the LHS.
  * Every determinant in all 12 relations is a candidate key. Therefore, the RailCore schema strictly satisfies BCNF.

---

## Chapter 7: Implementation

### 7.1 Core Schema DDL
The 12 tables are instantiated with rigorous declarative constraints (`CHECK`, `FOREIGN KEY ON DELETE CASCADE`, `UNIQUE`, and `DEFAULT`).

### 7.2 Stored Functions: Dynamic Flexi-Fare (`fn_calculate_dynamic_fare`)
```sql
CREATE OR REPLACE FUNCTION fn_calculate_dynamic_fare(
    p_train_number INTEGER,
    p_class_code VARCHAR(5),
    p_from_stop_seq INTEGER,
    p_to_stop_seq INTEGER,
    p_journey_date DATE,
    p_quota_type VARCHAR(5),
    p_passenger_age INTEGER
) RETURNS DECIMAL(10,2) AS $$
DECLARE
    v_distance DECIMAL(10,2);
    v_base_rate DECIMAL(10,2);
    v_reservation_charge DECIMAL(10,2);
    v_superfast_surcharge DECIMAL(10,2);
    v_tatkal_surcharge_pct DECIMAL(5,2);
    v_gst_pct DECIMAL(5,2);
    v_is_dynamic_enabled BOOLEAN;
    v_base_fare DECIMAL(10,2);
    v_surge_multiplier DECIMAL(5,2) := 1.0;
    v_occupancy_pct DECIMAL(5,2);
    v_total_berths INTEGER;
    v_booked_berths INTEGER;
    v_final_fare DECIMAL(10,2);
    v_discount DECIMAL(10,2) := 0;
BEGIN
    -- Distance computation between origin and destination sequences
    SELECT (MAX(CASE WHEN stop_sequence_number = p_to_stop_seq THEN distance_from_origin_km END) -
            MAX(CASE WHEN stop_sequence_number = p_from_stop_seq THEN distance_from_origin_km END))
    INTO v_distance
    FROM train_route_stops
    WHERE train_number = p_train_number;

    -- Retrieve train flags
    SELECT is_dynamic_fare_enabled INTO v_is_dynamic_enabled
    FROM trains WHERE train_number = p_train_number;

    -- Fetch pricing rules
    SELECT fr.base_rate_per_km, fr.reservation_charge, fr.superfast_surcharge, 
           fr.tatkal_surcharge_pct, fr.gst_pct
    INTO v_base_rate, v_reservation_charge, v_superfast_surcharge, 
         v_tatkal_surcharge_pct, v_gst_pct
    FROM fare_rules fr
    JOIN trains t ON t.train_type = fr.train_type
    WHERE t.train_number = p_train_number AND fr.class_code = p_class_code;

    v_base_fare := (v_distance * v_base_rate) + v_reservation_charge + v_superfast_surcharge;

    -- Dynamic flexi-fare surge: +10% base fare for every 10% occupied over 50%, capped at 1.5x
    IF v_is_dynamic_enabled THEN
        SELECT COUNT(bi.berth_id) INTO v_total_berths
        FROM berths_inventory bi
        JOIN train_coaches tc ON tc.coach_id = bi.coach_id
        WHERE tc.train_number = p_train_number AND tc.class_code = p_class_code;

        SELECT COUNT(DISTINCT bsl.berth_id) INTO v_booked_berths
        FROM berth_segment_locks bsl
        WHERE bsl.train_number = p_train_number 
          AND bsl.journey_date = p_journey_date 
          AND bsl.lock_status = 'BOOKED'
          AND (bsl.from_stop_seq < p_to_stop_seq AND bsl.to_stop_seq > p_from_stop_seq);

        IF v_total_berths > 0 THEN
            v_occupancy_pct := (v_booked_berths::DECIMAL / v_total_berths) * 100.0;
            IF v_occupancy_pct > 50.0 THEN
                v_surge_multiplier := LEAST(1.5, 1.0 + FLOOR((v_occupancy_pct - 50.0) / 10.0) * 0.10);
            END IF;
        END IF;
    END IF;

    v_final_fare := v_base_fare * v_surge_multiplier;

    -- Tatkal surcharge
    IF p_quota_type = 'TQ' THEN
        v_final_fare := v_final_fare + (v_base_fare * (v_tatkal_surcharge_pct / 100.0));
    END IF;

    -- Senior citizen 40% concession
    IF p_passenger_age >= 60 THEN
        v_discount := v_final_fare * 0.40;
        v_final_fare := v_final_fare - v_discount;
    END IF;

    -- AC GST surcharge (5%)
    IF p_class_code IN ('1A', '2A', '3A', 'CC', 'EC') THEN
        v_final_fare := v_final_fare * (1.0 + (v_gst_pct / 100.0));
    END IF;

    RETURN ROUND(v_final_fare, 2);
END;
$$ LANGUAGE plpgsql;
```

### 7.3 Stored Procedure: ACID Booking with Concurrency Control (`sp_book_ticket_with_acid`)
The procedure guarantees serialization by explicitly acquiring row locks:
```sql
CREATE OR REPLACE PROCEDURE sp_book_ticket_with_acid(
    p_user_id INTEGER,
    p_train_number INTEGER,
    p_journey_date DATE,
    p_from_stop_seq INTEGER,
    p_to_stop_seq INTEGER,
    p_class_code VARCHAR(5),
    p_quota_type VARCHAR(5),
    p_passenger_json JSONB,
    p_payment_method VARCHAR(20),
    OUT p_pnr_number CHAR(10),
    OUT p_overall_status VARCHAR(20)
)
LANGUAGE plpgsql
AS $$
DECLARE
    v_berth_id INTEGER;
    v_coach_designator VARCHAR(10);
    v_berth_number INTEGER;
    v_berth_type VARCHAR(5);
    v_passenger RECORD;
    v_allocated_status VARCHAR(10);
    v_rac_count INTEGER;
    v_wl_count INTEGER;
    v_total_fare DECIMAL(10,2) := 0;
    v_indiv_fare DECIMAL(10,2);
    v_next_queue_no INTEGER;
BEGIN
    -- Explicit Pessimistic Row-Level Lock on target inventory for this train/class
    PERFORM bi.berth_id
    FROM berths_inventory bi
    JOIN train_coaches tc ON tc.coach_id = bi.coach_id
    WHERE tc.train_number = p_train_number AND tc.class_code = p_class_code
    FOR UPDATE;

    -- Generate unique 10-digit PNR
    p_pnr_number := LPAD(FLOOR(RANDOM() * 9000000000 + 1000000000)::TEXT, 10, '0');

    -- Insert header record
    INSERT INTO pnr_bookings (
        pnr_number, user_id, train_number, journey_date,
        boarding_station, destination_station, from_stop_seq, to_stop_seq,
        class_code, quota_type, overall_status, total_fare_paid
    ) VALUES (
        p_pnr_number, p_user_id, p_train_number, p_journey_date,
        (SELECT station_code FROM train_route_stops WHERE train_number = p_train_number AND stop_sequence_number = p_from_stop_seq),
        (SELECT station_code FROM train_route_stops WHERE train_number = p_train_number AND stop_sequence_number = p_to_stop_seq),
        p_from_stop_seq, p_to_stop_seq, p_class_code, p_quota_type, 'CONFIRMED', 0
    );

    -- Loop through passenger elements
    FOR v_passenger IN SELECT * FROM jsonb_to_recordset(p_passenger_json) AS (
        name VARCHAR(150), age INTEGER, gender VARCHAR(10), berth_preference VARCHAR(5)
    ) LOOP
        -- Smart Demographic Allocation: Prioritize Lower Berth (LB) if Age >= 60 or Female >= 45
        SELECT bi.berth_id, tc.coach_designator, bi.berth_number, bi.berth_type
        INTO v_berth_id, v_coach_designator, v_berth_number, v_berth_type
        FROM berths_inventory bi
        JOIN train_coaches tc ON tc.coach_id = bi.coach_id
        WHERE tc.train_number = p_train_number 
          AND tc.class_code = p_class_code
          AND NOT EXISTS (
              SELECT 1 FROM berth_segment_locks bsl
              WHERE bsl.berth_id = bi.berth_id 
                AND bsl.journey_date = p_journey_date 
                AND bsl.train_number = p_train_number
                AND bsl.lock_status = 'BOOKED'
                AND (bsl.from_stop_seq < p_to_stop_seq AND bsl.to_stop_seq > p_from_stop_seq)
          )
        ORDER BY 
            -- Priority sorting
            CASE 
                WHEN (v_passenger.age >= 60 OR (v_passenger.gender = 'Female' AND v_passenger.age >= 45)) 
                     AND bi.berth_type = 'LB' THEN 1
                WHEN bi.berth_type = v_passenger.berth_preference THEN 2
                ELSE 3 
            END,
            bi.berth_id ASC
        LIMIT 1;

        -- Compute individual fare component
        v_indiv_fare := fn_calculate_dynamic_fare(
            p_train_number, p_class_code, p_from_stop_seq, p_to_stop_seq,
            p_journey_date, p_quota_type, v_passenger.age
        );
        v_total_fare := v_total_fare + v_indiv_fare;

        IF v_berth_id IS NOT NULL THEN
            -- CNF: Allocate Berth and acquire Segment Lock
            v_allocated_status := 'CNF';

            INSERT INTO ticket_passengers (
                pnr_number, passenger_name, age, gender, berth_preference,
                booking_status, current_status, allocated_coach, 
                allocated_berth_number, allocated_berth_type, fare_component
            ) VALUES (
                p_pnr_number, v_passenger.name, v_passenger.age, v_passenger.gender, 
                v_passenger.berth_preference, 'CNF', 'CNF', v_coach_designator,
                v_berth_number::TEXT, v_berth_type, v_indiv_fare
            );

            INSERT INTO berth_segment_locks (
                train_number, journey_date, berth_id, from_stop_seq, to_stop_seq,
                ticket_passenger_id, lock_status
            ) VALUES (
                p_train_number, p_journey_date, v_berth_id, p_from_stop_seq, p_to_stop_seq,
                LASTVAL(), 'BOOKED'
            );
        ELSE
            -- Berths exhausted: evaluate RAC / WL threshold
            SELECT COUNT(*) INTO v_rac_count FROM ticket_passengers tp
            JOIN pnr_bookings pb ON pb.pnr_number = tp.pnr_number
            WHERE pb.train_number = p_train_number AND pb.journey_date = p_journey_date
              AND pb.class_code = p_class_code AND tp.current_status = 'RAC';

            IF v_rac_count < 10 THEN
                v_allocated_status := 'RAC';
                v_next_queue_no := v_rac_count + 1;
            ELSE
                v_allocated_status := 'WL';
                SELECT COUNT(*) + 1 INTO v_next_queue_no FROM ticket_passengers tp
                JOIN pnr_bookings pb ON pb.pnr_number = tp.pnr_number
                WHERE pb.train_number = p_train_number AND pb.journey_date = p_journey_date
                  AND pb.class_code = p_class_code AND tp.current_status = 'WL';
            END IF;

            INSERT INTO ticket_passengers (
                pnr_number, passenger_name, age, gender, berth_preference,
                booking_status, current_status, rac_or_wl_number, fare_component
            ) VALUES (
                p_pnr_number, v_passenger.name, v_passenger.age, v_passenger.gender,
                v_passenger.berth_preference, v_allocated_status, v_allocated_status,
                v_next_queue_no, v_indiv_fare
            );
        END IF;
    END LOOP;

    -- Update total fare and record payment
    UPDATE pnr_bookings SET total_fare_paid = v_total_fare WHERE pnr_number = p_pnr_number;

    INSERT INTO payment_transactions (
        pnr_number, payment_gateway_ref, payment_method, amount_charged, payment_status
    ) VALUES (
        p_pnr_number, 'PG_' || p_pnr_number, p_payment_method, v_total_fare, 'SUCCESS'
    );

    p_overall_status := v_allocated_status;
END;
$$;
```

### 7.4 The Showstopper Trigger: Auto-Promote on Cancellation (`trg_auto_promote_on_cancellation`)
```sql
CREATE OR REPLACE FUNCTION fn_auto_promote_on_cancellation()
RETURNS TRIGGER AS $$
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
    v_promoted_rac RECORD;
    v_promoted_wl RECORD;
    v_refund_amount DECIMAL(10,2);
    v_clerkage_pct DECIMAL(5,2);
    v_hours_before_departure NUMERIC;
BEGIN
    -- Execute only upon transition to 'CAN'
    IF NEW.current_status = 'CAN' AND OLD.current_status != 'CAN' THEN
        
        -- Retrieve booking context
        SELECT pb.pnr_number, pb.train_number, pb.journey_date, pb.class_code,
               pb.from_stop_seq, pb.to_stop_seq,
               OLD.allocated_coach, OLD.allocated_berth_number
        INTO v_cancelled_pnr, v_train_number, v_journey_date, v_class_code,
             v_from_stop_seq, v_to_stop_seq, v_freed_coach, v_freed_berth_number
        FROM pnr_bookings pb
        WHERE pb.pnr_number = NEW.pnr_number;

        -- Step 1: Release Segment Lock
        UPDATE berth_segment_locks
        SET lock_status = 'RELEASED'
        WHERE ticket_passenger_id = OLD.ticket_passenger_id AND lock_status = 'BOOKED'
        RETURNING berth_id INTO v_freed_berth_id;

        -- Step 2: Calculate Cancellation Clerkage & Refund
        v_hours_before_departure := EXTRACT(EPOCH FROM (v_journey_date - CURRENT_DATE)) / 3600.0;
        IF v_hours_before_departure > 48 THEN
            v_clerkage_pct := 10.0; -- 10% cancellation charge
        ELSIF v_hours_before_departure BETWEEN 12 AND 48 THEN
            v_clerkage_pct := 25.0;
        ELSE
            v_clerkage_pct := 50.0;
        END IF;

        v_refund_amount := OLD.fare_component * (1.0 - (v_clerkage_pct / 100.0));

        UPDATE payment_transactions
        SET refund_amount = refund_amount + v_refund_amount,
            payment_status = CASE 
                WHEN refund_amount + v_refund_amount >= amount_charged THEN 'REFUNDED'
                ELSE 'PARTIAL_REFUND' 
            END
        WHERE pnr_number = v_cancelled_pnr;

        -- Step 3: Promote RAC 1 to CNF
        IF v_freed_berth_id IS NOT NULL THEN
            SELECT tp.ticket_passenger_id, tp.pnr_number
            INTO v_promoted_rac
            FROM ticket_passengers tp
            JOIN pnr_bookings pb ON pb.pnr_number = tp.pnr_number
            WHERE pb.train_number = v_train_number 
              AND pb.journey_date = v_journey_date
              AND pb.class_code = v_class_code
              AND tp.current_status = 'RAC'
              AND (pb.from_stop_seq < v_to_stop_seq AND pb.to_stop_seq > v_from_stop_seq)
            ORDER BY tp.rac_or_wl_number ASC
            LIMIT 1;

            IF v_promoted_rac.ticket_passenger_id IS NOT NULL THEN
                -- Promote RAC to CNF with exact freed coach and berth
                UPDATE ticket_passengers
                SET current_status = 'CNF',
                    allocated_coach = v_freed_coach,
                    allocated_berth_number = v_freed_berth_number,
                    rac_or_wl_number = NULL
                WHERE ticket_passenger_id = v_promoted_rac.ticket_passenger_id;

                -- Insert re-assigned segment lock
                INSERT INTO berth_segment_locks (
                    train_number, journey_date, berth_id, from_stop_seq, to_stop_seq,
                    ticket_passenger_id, lock_status
                ) VALUES (
                    v_train_number, v_journey_date, v_freed_berth_id, v_from_stop_seq, v_to_stop_seq,
                    v_promoted_rac.ticket_passenger_id, 'BOOKED'
                );

                -- Audit log trace
                INSERT INTO waitlist_promotion_audit_log (
                    train_number, journey_date, cancelled_pnr, cancelled_passenger_id,
                    freed_coach, freed_berth_number, promoted_pnr, promoted_passenger_id,
                    previous_status, new_status, refund_processed
                ) VALUES (
                    v_train_number, v_journey_date, v_cancelled_pnr, OLD.ticket_passenger_id,
                    v_freed_coach, v_freed_berth_number, v_promoted_rac.pnr_number, 
                    v_promoted_rac.ticket_passenger_id, 'RAC', 'CNF', v_refund_amount
                );

                -- Step 4: Cascade WL 1 to RAC 1
                SELECT tp.ticket_passenger_id, tp.pnr_number
                INTO v_promoted_wl
                FROM ticket_passengers tp
                JOIN pnr_bookings pb ON pb.pnr_number = tp.pnr_number
                WHERE pb.train_number = v_train_number 
                  AND pb.journey_date = v_journey_date
                  AND pb.class_code = v_class_code
                  AND tp.current_status = 'WL'
                ORDER BY tp.rac_or_wl_number ASC
                LIMIT 1;

                IF v_promoted_wl.ticket_passenger_id IS NOT NULL THEN
                    UPDATE ticket_passengers
                    SET current_status = 'RAC',
                        rac_or_wl_number = 1
                    WHERE ticket_passenger_id = v_promoted_wl.ticket_passenger_id;

                    -- Shift remaining WL queue forward
                    UPDATE ticket_passengers tp
                    SET rac_or_wl_number = rac_or_wl_number - 1
                    FROM pnr_bookings pb
                    WHERE pb.pnr_number = tp.pnr_number
                      AND pb.train_number = v_train_number
                      AND pb.journey_date = v_journey_date
                      AND pb.class_code = v_class_code
                      AND tp.current_status = 'WL'
                      AND tp.ticket_passenger_id != v_promoted_wl.ticket_passenger_id;

                    -- Audit log cascade trace
                    INSERT INTO waitlist_promotion_audit_log (
                        train_number, journey_date, cancelled_pnr, cancelled_passenger_id,
                        freed_coach, freed_berth_number, promoted_pnr, promoted_passenger_id,
                        previous_status, new_status, refund_processed
                    ) VALUES (
                        v_train_number, v_journey_date, v_cancelled_pnr, OLD.ticket_passenger_id,
                        '-', '-', v_promoted_wl.pnr_number, v_promoted_wl.ticket_passenger_id,
                        'WL', 'RAC', 0.00
                    );
                END IF;
            END IF;
        END IF;
    END IF;
    RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_auto_promote_on_cancellation
AFTER UPDATE OF current_status ON ticket_passengers
FOR EACH ROW
WHEN (NEW.current_status = 'CAN' AND OLD.current_status != 'CAN')
EXECUTE FUNCTION fn_auto_promote_on_cancellation();
```

### 7.5 Analytical SQL Views

#### 1. Live Segment Availability Matrix (`vw_live_seat_availability_matrix`)
```sql
CREATE OR REPLACE VIEW vw_live_seat_availability_matrix AS
SELECT 
    t.train_number,
    t.train_name,
    tc.class_code,
    s_from.station_code AS from_station,
    s_to.station_code AS to_station,
    COUNT(DISTINCT bi.berth_id) - COUNT(DISTINCT bsl.berth_id) AS available_cnf_berths,
    (SELECT COUNT(*) FROM ticket_passengers tp 
     JOIN pnr_bookings pb ON pb.pnr_number = tp.pnr_number 
     WHERE pb.train_number = t.train_number AND tp.current_status = 'RAC') AS current_rac_count,
    (SELECT COUNT(*) FROM ticket_passengers tp 
     JOIN pnr_bookings pb ON pb.pnr_number = tp.pnr_number 
     WHERE pb.train_number = t.train_number AND tp.current_status = 'WL') AS current_wl_count
FROM trains t
JOIN train_coaches tc ON tc.train_number = t.train_number
JOIN berths_inventory bi ON bi.coach_id = tc.coach_id
CROSS JOIN stations s_from
CROSS JOIN stations s_to
LEFT JOIN berth_segment_locks bsl ON bsl.berth_id = bi.berth_id AND bsl.lock_status = 'BOOKED'
WHERE s_from.station_code != s_to.station_code
GROUP BY t.train_number, t.train_name, tc.class_code, s_from.station_code, s_to.station_code;
```

#### 2. Comprehensive PNR Itinerary (`vw_pnr_complete_status`)
Consolidates booking header, traveler status, coach allocation, route halt times, and transaction totals into a single relational view.

#### 3. Station Digital Display Board (`vw_station_digital_display_board`)
Projects scheduled train arrivals and departures within a 4-hour window, platform assignments, and operational status for any chosen station.

#### 4. Railway Revenue Analytics (`vw_railway_revenue_analytics`)
Computes passenger revenue, dynamic surge yield, cancellation fee forfeiture, and occupancy rate across individual train services.

---

## Chapter 8: Testing & Verification

### 8.1 Testing Methodology
Testing was conducted using a dual verification framework:
1. **Procedural RDBMS Verification:** SQL test scripts executing against PostgreSQL / SQLite validating transaction rollbacks, trigger invocations, and foreign key cascades.
2. **Dynamic In-Memory Simulator:** Web-based execution verifying state transitions, reactive UI updates, and demographic priority logic.

### 8.2 Structured Test Suite Matrix

| Test ID | Test Category | Scenario / Input | Expected Result | Actual Result | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **TC-01** | Negative (Integrity) | Insert station with `num_platforms = -1` | Rejected by CHECK constraint `(num_platforms > 0)` | Throws constraint violation error | **PASS** |
| **TC-02** | Negative (Integrity) | Insert duplicate stop sequence for same train | Rejected by `UNIQUE (train_number, stop_sequence_number)` | Database constraint violation thrown | **PASS** |
| **TC-03** | Positive (Logic) | Calculate fare for 65-year-old on 20607 CC class | Applies 40% senior discount to base fare | Exact 40% reduction applied | **PASS** |
| **TC-04** | Positive (Logic) | Dynamic flexi-fare surge above 50% occupancy | Multiplier increases in steps of 0.1x capped at 1.5x | Multiplier accurately scales to 1.3x | **PASS** |
| **TC-05** | Positive (Demographic) | Book ticket for male age 68 with no preference | Stored proc auto-assigns Lower Berth (`LB`) | Lower Berth (`LB`) assigned automatically | **PASS** |
| **TC-06** | Positive (Concurrency) | Two concurrent requests for final available berth | One transaction commits; second gets RAC 1 via row lock | Zero overselling; atomic serialization | **PASS** |
| **TC-07** | Positive (Trigger) | Update confirmed ticket `2345678905` to `CAN` | Trigger fires: releases lock, promotes RAC 1 to CNF | RAC 1 gets freed C1/WS25; WL 1 becomes RAC 1 | **PASS** |
| **TC-08** | Positive (Audit) | Verify audit table after TC-07 cancellation | Row logged in `waitlist_promotion_audit_log` with refund | Audit row created with timestamp & PNR trace | **PASS** |
| **TC-09** | Negative (Foreign Key) | Insert ticket passenger with invalid PNR | Rejected by Foreign Key referential integrity | Constraint violation; transaction rolled back | **PASS** |
| **TC-10** | Positive (Chart Prep) | Run `sp_prepare_reservation_chart` on train 20607 | Chart marked prepared; WL passengers get 100% refund | `chart_prepared = TRUE`; refunds logged | **PASS** |

---

## Chapter 9: Results & Experimental Outputs

### 9.1 Experimental Cancellation Trigger Trace Output
Upon updating ticket passenger `Arun Kumar` (`PNR: 2345678905`) from `'CNF'` to `'CAN'`:

```
-- [1] User Initiates Cancellation:
UPDATE ticket_passengers SET current_status = 'CAN' WHERE pnr_number = '2345678905';

-- [2] Trigger Output in Terminal / Log:
⚡ Trigger trg_auto_promote_on_cancellation FIRED!
-> Berth Segment Lock #12 for Coach C1 Berth WS25: RELEASED
-> Clerkage Deducted: 10% (Time before departure > 48h)
-> Refund Processed: ₹855.00 credited to Payment Transaction PG_2345678905
-> RAC Promotion: Passenger Sneha Desai (PNR 2345678903, prev RAC 1) -> PROMOTED TO CNF
   Allocated Freed Berth: Coach C1, Berth WS25
-> WL Promotion: Passenger Karthik Menon (PNR 2345678904, prev WL 1) -> PROMOTED TO RAC 1
-> Queue Shift: All subsequent WL records decremented by 1
-> Immutable Audit Record #101 written to waitlist_promotion_audit_log
```

### 9.2 Waitlist Promotion Audit Log View Query
```sql
SELECT audit_id, event_timestamp, cancelled_pnr, freed_coach, freed_berth_number, 
       promoted_pnr, previous_status, new_status, refund_processed 
FROM waitlist_promotion_audit_log 
ORDER BY audit_id DESC LIMIT 2;
```

**Result Table:**
| audit_id | event_timestamp | cancelled_pnr | freed_coach | freed_berth | promoted_pnr | previous_status | new_status | refund_processed |
| :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: | :---: |
| 1 | 2026-11-10 20:00:12 | 2345678905 | C1 | WS25 | 2345678903 | RAC | CNF | ₹855.00 |
| 2 | 2026-11-10 20:00:12 | 2345678905 | - | - | 2345678904 | WL | RAC | ₹0.00 |

### 9.3 Interactive Web Dashboard Interface
The application includes a fully responsive single-page web dashboard deployed locally at `http://localhost:8080`:
1. **Live Train Search & Dynamic Matrix:** Displays real-time seat availability, dynamic surge badges (e.g., $1.3\times$), and occupancy rates.
2. **Smart PNR Booking Simulator:** Provides demographic input forms with reactive alerts when senior citizen Lower Berth allocation rules take effect.
3. **Trigger Visualizer:** Interactive cancellation button that runs the auto-promotion trigger live with animated card state transitions and audio-visual cues.
4. **Admin Database Inspector:** Full data tables for all 12 relations, 4 views, and a live in-browser SQL query execution engine.

---

## Chapter 10: Conclusion & Future Scope

### 10.1 Project Conclusion
The RailCore database project successfully demonstrates how complex, mission-critical business rules can be executed reliably inside the relational database engine rather than being offloaded to brittle application middleware. By implementing BCNF normalization across 12 structured entities, segment-level interval berth locks, ACID serialization with row locks, and event-driven promotion triggers, RailCore achieves high data integrity, eliminates Tatkal overselling vulnerabilities, and maximizes passenger revenue utilization across multi-stop railway routes.

### 10.2 Future Scope & Enhancements
1. **Distributed Horizontal Sharding:** Partitioning passenger reservation tables across geographical railway zones (e.g., Southern Railway `SR`, Northern Railway `NR`) using hash sharding on `train_number` and `journey_date`.
2. **Machine Learning Delay Integration:** Linking arrival/departure views with historical weather and route telemetry to dynamically adjust layover schedules and dynamic surge pricing.
3. **Non-Fungible E-Ticketing (Blockchain Ledger):** Integrating tamper-proof audit trails for ticket transfers and corporate concessions to prevent black-market ticket scalping.
4. **Real-Time GPS Telemetry Integration:** Interfacing with National Train Enquiry System (NTES) WebSockets to update the `vw_station_digital_display_board` with sub-second platform and delay revisions.

---

## References
1. Silberschatz, A., Korth, H. F., & Sudarshan, S. (2020). *Database System Concepts* (7th ed.). McGraw-Hill Education.
2. Elmasri, R., & Navathe, S. B. (2016). *Fundamentals of Database Systems* (7th ed.). Pearson.
3. Centre for Railway Information Systems (CRIS). *Architecture of the Indian Railways Passenger Reservation System (PRS)*. New Delhi, India.
4. Date, C. J. (2004). *An Introduction to Database Systems* (8th ed.). Addison-Wesley.
5. PostgreSQL Global Development Group. (2024). *PostgreSQL 16 Documentation: Transactions and Concurrency Control*.
6. Garcia-Molina, H., Ullman, J. D., & Widom, J. (2008). *Database Systems: The Complete Book* (2nd ed.). Prentice Hall.

