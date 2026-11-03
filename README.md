# RailCore: Next-Gen Railway Management Database System
### Complete Production-Grade DBMS Implementation

## 📦 Deliverables Created

### 1. Complete SQL Schema & Implementation
**File:** ailcore_complete_schema.sql (Master file with everything)

**Includes:**
- ✅ 12 BCNF-normalized tables with full DDL
- ✅ All Foreign Keys with CASCADE/RESTRICT rules
- ✅ CHECK constraints and validation
- ✅ Strategic B-Tree and Composite Indexes
- ✅ Dynamic Fare Calculation Function (n_calculate_dynamic_fare)
- ✅ ACID-Compliant Booking Procedure (sp_book_ticket_with_acid)
- ✅ Auto-Promotion Trigger (	rg_auto_promote_on_cancellation) - **THE SHOWSTOPPER**
- ✅ Chart Preparation Procedure (sp_prepare_reservation_chart)
- ✅ 4 Analytical Views (Availability, PNR Status, Display Board, Revenue)
- ✅ Realistic Indian Railways Seed Data (Stations, Trains, Routes, Passengers, Bookings)

### 2. ER Diagram (Mermaid.js)
**File:** ER_Diagram.md

Complete entity-relationship diagram showing all 12 tables with:
- Primary Keys (PK)
- Foreign Keys (FK)
- Cardinalities (1:1, 1:N, M:N)
- All attributes with data types
- Relationship descriptions

### 3. Interactive Web Dashboard
**File:** ailcore_dashboard.html

**Features:**
- 🔍 **Live Train Search** - Real-time availability matrix with surge pricing badges
- 🎫 **Smart Booking Simulator** - Demonstrates automatic Lower Berth allocation for seniors/ladies
- ❌ **Cancellation Trigger Visualizer** - One-click cancellation with animated RAC→CNF and WL→RAC promotions
- ⚙️ **Admin Database Inspector** - Table viewer, SQL console, audit logs
- 📊 Real-time status updates with color-coded badges (CNF/RAC/WL/CAN)

## 🚀 Quick Start Guide

### Step 1: Database Setup (PostgreSQL)

\\\ash
# Create database
createdb railcore_db

# Execute complete schema
psql -d railcore_db -f railcore_complete_schema.sql
\\\

### Step 2: View ER Diagram

1. Open ER_Diagram.md in any Mermaid-compatible viewer:
   - GitHub (renders automatically)
   - VS Code with Mermaid extension
   - https://mermaid.live (paste the code)

### Step 3: Launch Dashboard

Simply open ailcore_dashboard.html in any modern web browser (Chrome, Firefox, Edge)

## 🎯 Key Features to Demo

### 1. Multi-Segment Berth Reuse
The erth_segment_locks table allows the same berth to be allocated to different passengers for non-overlapping journey segments:
- Passenger A: Station 1 → Station 5 (Berth LB1)
- Passenger B: Station 6 → Station 10 (Same Berth LB1)

**Test Query:**
\\\sql
SELECT * FROM berth_segment_locks WHERE berth_id = 1;
\\\

### 2. Dynamic Surge Pricing
The n_calculate_dynamic_fare function automatically applies surge pricing:
- +10% base fare for every 10% of berths booked
- Capped at 1.5x maximum
- Senior Citizen discount (40%)
- GST on AC classes (5%)

**Test Query:**
\\\sql
SELECT fn_calculate_dynamic_fare(20607, 'CC', 1, 4, CURRENT_DATE + 1, 'GN', 65);
-- Should return discounted fare for senior citizen
\\\

### 3. Auto-Promotion Trigger (THE SHOWSTOPPER!)

**Execute this to see magic happen:**
\\\sql
-- Before: Check current statuses
SELECT pnr_number, passenger_name, current_status, allocated_berth_number, rac_or_wl_number 
FROM ticket_passengers 
WHERE pnr_number IN ('2345678903', '2345678904', '2345678905');

-- Cancel a confirmed ticket
UPDATE ticket_passengers 
SET current_status = 'CAN' 
WHERE pnr_number = '2345678905';

-- After: RAC 1 becomes CNF, WL 1 becomes RAC
SELECT pnr_number, passenger_name, current_status, allocated_berth_number, rac_or_wl_number 
FROM ticket_passengers 
WHERE pnr_number IN ('2345678903', '2345678904', '2345678905');

-- Check audit log
SELECT * FROM waitlist_promotion_audit_log ORDER BY event_timestamp DESC LIMIT 5;
\\\

### 4. ACID Booking with Concurrency Control

**Simulate Tatkal rush (multiple concurrent bookings):**
\\\sql
-- Open 3 separate psql sessions and run simultaneously:
DO 
DECLARE
    v_pnr CHAR(10);
    v_status VARCHAR(50);
BEGIN
    CALL sp_book_ticket_with_acid(
        1,  -- user_id
        20607,  -- train_number
        CURRENT_DATE + 1,  -- journey_date
        1,  -- from_stop_seq
        4,  -- to_stop_seq
        'CC',  -- class_code
        'TQ',  -- quota_type (Tatkal)
        '[{"name":"Test User","age":30,"gender":"Male","berth_preference":"WS"}]'::JSON,
        'UPI',  -- payment_method
        v_pnr,
        v_status
    );
    RAISE NOTICE 'PNR: %, Status: %', v_pnr, v_status;
END;
;
\\\

## 📊 Analytical Views

### 1. Live Seat Availability Matrix
\\\sql
SELECT * FROM vw_live_seat_availability_matrix WHERE train_number = 20607;
\\\

### 2. Complete PNR Status
\\\sql
SELECT * FROM vw_pnr_complete_status WHERE pnr_number = '2345678901';
\\\

### 3. Station Display Board
\\\sql
SELECT * FROM vw_station_digital_display_board WHERE station_code = 'SBC';
\\\

### 4. Revenue Analytics
\\\sql
SELECT * FROM vw_railway_revenue_analytics WHERE train_number = 20607;
\\\

## 🎓 For Academic Presentation

### Screenshot Checklist:
1. ✅ ER Diagram (from Mermaid renderer)
2. ✅ Database schema (pgAdmin4 or DBeaver showing all tables)
3. ✅ Train search results with surge pricing badges (Dashboard Tab 1)
4. ✅ Smart booking with Lower Berth allocation for senior (Dashboard Tab 2)
5. ✅ Cancellation trigger execution with visual promotion animation (Dashboard Tab 3)
6. ✅ Audit log table showing promotion history (Dashboard Tab 3)
7. ✅ Admin inspector showing live table data (Dashboard Tab 4)
8. ✅ SQL query execution showing views output (Dashboard Tab 4)
9. ✅ Revenue analytics view results (pgAdmin/psql)
10. ✅ Berth segment locks table showing multi-leg reuse (pgAdmin/psql)

### Key Points for Evaluation:
- ✅ **BCNF Normalization**: No transitive dependencies, all tables properly normalized
- ✅ **Referential Integrity**: 13 foreign keys with appropriate CASCADE/RESTRICT
- ✅ **Concurrency Control**: SERIALIZABLE isolation + SELECT FOR UPDATE locks
- ✅ **Advanced SQL**: Triggers, Stored Procedures, Functions, Views
- ✅ **Real-World Complexity**: Multi-segment berth reuse (rare in academic projects!)
- ✅ **Business Logic**: Dynamic pricing, automatic promotions, quota priorities
- ✅ **Data Integrity**: 12 CHECK constraints, UNIQUE constraints, NOT NULL
- ✅ **Performance**: 12 strategic indexes (B-Tree + Composite)
- ✅ **Audit Trail**: Complete promotion history with timestamps

## 📁 File Structure

\\\
DBMS/
├── railcore_complete_schema.sql      # Master SQL file (ALL-IN-ONE)
├── schema_part1.sql                  # Tables DDL
├── schema_part2_functions.sql        # fn_calculate_dynamic_fare
├── schema_part3_procedures.sql       # sp_book_ticket_with_acid, sp_prepare_chart
├── schema_part4_triggers.sql         # trg_auto_promote_on_cancellation
├── schema_part5_views.sql            # 4 analytical views
├── schema_part6_seed_data_1.sql      # Stations, trains, routes, coaches
├── schema_part7_seed_data_2.sql      # Berths, passengers, bookings
├── ER_Diagram.md                     # Mermaid.js ER diagram
├── railcore_dashboard.html           # Interactive web dashboard
└── README.md                         # This file
\\\

## 🔧 Technical Specifications

- **Database:** PostgreSQL 14+ / MySQL 8.0+
- **Normalization:** BCNF (Boyce-Codd Normal Form)
- **Transaction Isolation:** SERIALIZABLE
- **Locking Mechanism:** Row-level (SELECT FOR UPDATE)
- **Tables:** 12 (fully normalized)
- **Functions:** 1 (dynamic fare calculation)
- **Stored Procedures:** 2 (booking, chart preparation)
- **Triggers:** 1 (auto-promotion on cancellation)
- **Views:** 4 (availability, status, display, analytics)
- **Indexes:** 12+ (B-Tree + Composite)
- **Foreign Keys:** 13 (with appropriate cascades)
- **CHECK Constraints:** 12+
- **Seed Data:** 8 stations, 4 trains, 100+ berths, 18 passengers, 5 bookings

## 🏆 Unique Selling Points (USPs)

1. **Segment-Wise Berth Allocation**: Industry-level complexity (same berth, multiple non-overlapping journeys)
2. **Real-Time Auto-Promotion**: Trigger automatically promotes RAC/WL when CNF cancels
3. **Dynamic Surge Pricing**: Occupancy-based fare calculation with concession logic
4. **ACID Compliance**: Production-grade concurrency control for Tatkal rush scenarios
5. **Complete Audit Trail**: Every promotion logged with timestamps and berth details
6. **Interactive Dashboard**: Visual execution of complex database operations

## ⏱️ Estimated Execution Time

- Schema creation: ~5 seconds
- Seed data insertion: ~10 seconds
- Dashboard loading: Instant (client-side)

## 🎉 You're Done!

All files are ready in c:\Users\ullas\OneDrive\Desktop\DBMS\

**Next Steps:**
1. Execute ailcore_complete_schema.sql in PostgreSQL
2. Open ailcore_dashboard.html in browser
3. Take screenshots for your report
4. Render ER_Diagram.md for schema visualization

Good luck with your presentation! 🚂💨
