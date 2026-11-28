"""
RailCore SQLite Database Initializer
Creates railcore.db with all 12 tables, indexes, views, and seed data.
"""
import sqlite3
import os

DB_FILE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "railcore.db")

def init_database():
    if os.path.exists(DB_FILE):
        os.remove(DB_FILE)
        print(f"Removed existing {DB_FILE}")

    conn = sqlite3.connect(DB_FILE)
    cursor = conn.cursor()
    cursor.execute("PRAGMA foreign_keys = ON;")

    # 1. stations
    cursor.execute("""
    CREATE TABLE stations (
        station_code TEXT PRIMARY KEY,
        station_name TEXT NOT NULL,
        railway_zone TEXT NOT NULL,
        city TEXT NOT NULL,
        state TEXT NOT NULL,
        num_platforms INTEGER NOT NULL CHECK (num_platforms > 0),
        latitude REAL NOT NULL,
        longitude REAL NOT NULL
    );
    """)

    # 2. trains
    cursor.execute("""
    CREATE TABLE trains (
        train_number INTEGER PRIMARY KEY,
        train_name TEXT NOT NULL,
        train_type TEXT NOT NULL,
        running_days_bitmask TEXT NOT NULL CHECK (length(running_days_bitmask) = 7),
        is_dynamic_fare_enabled INTEGER NOT NULL DEFAULT 0,
        base_speed_kmph REAL NOT NULL CHECK (base_speed_kmph > 0)
    );
    """)

    # 3. train_route_stops
    cursor.execute("""
    CREATE TABLE train_route_stops (
        route_stop_id INTEGER PRIMARY KEY AUTOINCREMENT,
        train_number INTEGER NOT NULL REFERENCES trains(train_number) ON DELETE CASCADE,
        station_code TEXT NOT NULL REFERENCES stations(station_code),
        stop_sequence_number INTEGER NOT NULL CHECK (stop_sequence_number > 0),
        arrival_time TEXT,
        departure_time TEXT,
        halt_minutes INTEGER NOT NULL DEFAULT 0,
        distance_from_origin_km REAL NOT NULL CHECK (distance_from_origin_km >= 0),
        day_of_journey INTEGER NOT NULL DEFAULT 1,
        platform_number INTEGER NOT NULL CHECK (platform_number > 0),
        UNIQUE (train_number, stop_sequence_number)
    );
    """)

    # 4. train_coaches
    cursor.execute("""
    CREATE TABLE train_coaches (
        coach_id INTEGER PRIMARY KEY AUTOINCREMENT,
        train_number INTEGER NOT NULL REFERENCES trains(train_number) ON DELETE CASCADE,
        coach_position INTEGER NOT NULL CHECK (coach_position > 0),
        coach_designator TEXT NOT NULL,
        class_code TEXT NOT NULL,
        total_berths INTEGER NOT NULL CHECK (total_berths > 0),
        UNIQUE (train_number, coach_designator)
    );
    """)

    # 5. berths_inventory
    cursor.execute("""
    CREATE TABLE berths_inventory (
        berth_id INTEGER PRIMARY KEY AUTOINCREMENT,
        coach_id INTEGER NOT NULL REFERENCES train_coaches(coach_id) ON DELETE CASCADE,
        berth_number INTEGER NOT NULL CHECK (berth_number > 0),
        berth_type TEXT NOT NULL CHECK (berth_type IN ('LB','MB','UB','SL','SU','WS','MS','AS')),
        is_senior_citizen_quota INTEGER NOT NULL DEFAULT 0,
        is_ladies_quota INTEGER NOT NULL DEFAULT 0,
        UNIQUE (coach_id, berth_number)
    );
    """)

    # 6. passengers_users
    cursor.execute("""
    CREATE TABLE passengers_users (
        user_id INTEGER PRIMARY KEY AUTOINCREMENT,
        full_name TEXT NOT NULL,
        email TEXT UNIQUE NOT NULL,
        phone TEXT UNIQUE NOT NULL,
        dob TEXT NOT NULL,
        gender TEXT NOT NULL,
        kyc_verified INTEGER NOT NULL DEFAULT 0,
        concession_type TEXT NOT NULL DEFAULT 'None',
        created_at TEXT NOT NULL DEFAULT (datetime('now'))
    );
    """)

    # 7. fare_rules
    cursor.execute("""
    CREATE TABLE fare_rules (
        rule_id INTEGER PRIMARY KEY AUTOINCREMENT,
        train_type TEXT NOT NULL,
        class_code TEXT NOT NULL,
        base_rate_per_km REAL NOT NULL CHECK (base_rate_per_km > 0),
        reservation_charge REAL NOT NULL DEFAULT 0,
        superfast_surcharge REAL NOT NULL DEFAULT 0,
        tatkal_surcharge_pct REAL NOT NULL DEFAULT 0,
        gst_pct REAL NOT NULL DEFAULT 0,
        UNIQUE (train_type, class_code)
    );
    """)

    # 8. pnr_bookings
    cursor.execute("""
    CREATE TABLE pnr_bookings (
        pnr_number TEXT PRIMARY KEY CHECK (length(pnr_number) = 10),
        user_id INTEGER NOT NULL REFERENCES passengers_users(user_id),
        train_number INTEGER NOT NULL REFERENCES trains(train_number),
        journey_date TEXT NOT NULL,
        boarding_station TEXT NOT NULL REFERENCES stations(station_code),
        destination_station TEXT NOT NULL REFERENCES stations(station_code),
        from_stop_seq INTEGER NOT NULL,
        to_stop_seq INTEGER NOT NULL CHECK (to_stop_seq > from_stop_seq),
        class_code TEXT NOT NULL,
        quota_type TEXT NOT NULL DEFAULT 'GN',
        booking_timestamp TEXT NOT NULL DEFAULT (datetime('now')),
        overall_status TEXT NOT NULL DEFAULT 'CONFIRMED',
        total_fare_paid REAL NOT NULL DEFAULT 0,
        chart_prepared INTEGER NOT NULL DEFAULT 0
    );
    """)

    # 9. ticket_passengers
    cursor.execute("""
    CREATE TABLE ticket_passengers (
        ticket_passenger_id INTEGER PRIMARY KEY AUTOINCREMENT,
        pnr_number TEXT NOT NULL REFERENCES pnr_bookings(pnr_number) ON DELETE CASCADE,
        passenger_name TEXT NOT NULL,
        age INTEGER NOT NULL CHECK (age BETWEEN 1 AND 125),
        gender TEXT NOT NULL,
        berth_preference TEXT NOT NULL DEFAULT 'None',
        booking_status TEXT NOT NULL,
        current_status TEXT NOT NULL,
        allocated_coach TEXT,
        allocated_berth_number TEXT,
        allocated_berth_type TEXT,
        rac_or_wl_number INTEGER,
        fare_component REAL NOT NULL CHECK (fare_component > 0)
    );
    """)

    # 10. berth_segment_locks
    cursor.execute("""
    CREATE TABLE berth_segment_locks (
        lock_id INTEGER PRIMARY KEY AUTOINCREMENT,
        train_number INTEGER NOT NULL REFERENCES trains(train_number),
        journey_date TEXT NOT NULL,
        berth_id INTEGER NOT NULL REFERENCES berths_inventory(berth_id),
        from_stop_seq INTEGER NOT NULL,
        to_stop_seq INTEGER NOT NULL CHECK (to_stop_seq > from_stop_seq),
        ticket_passenger_id INTEGER NOT NULL REFERENCES ticket_passengers(ticket_passenger_id),
        lock_status TEXT NOT NULL CHECK (lock_status IN ('BOOKED', 'RELEASED'))
    );
    """)

    # 11. payment_transactions
    cursor.execute("""
    CREATE TABLE payment_transactions (
        txn_id INTEGER PRIMARY KEY AUTOINCREMENT,
        pnr_number TEXT NOT NULL REFERENCES pnr_bookings(pnr_number),
        payment_gateway_ref TEXT UNIQUE NOT NULL,
        payment_method TEXT NOT NULL,
        amount_charged REAL NOT NULL CHECK (amount_charged >= 0),
        refund_amount REAL NOT NULL DEFAULT 0,
        payment_status TEXT NOT NULL,
        txn_timestamp TEXT NOT NULL DEFAULT (datetime('now'))
    );
    """)

    # 12. waitlist_promotion_audit_log
    cursor.execute("""
    CREATE TABLE waitlist_promotion_audit_log (
        audit_id INTEGER PRIMARY KEY AUTOINCREMENT,
        event_timestamp TEXT NOT NULL DEFAULT (datetime('now')),
        train_number INTEGER NOT NULL,
        journey_date TEXT NOT NULL,
        cancelled_pnr TEXT NOT NULL,
        cancelled_passenger_id INTEGER NOT NULL,
        freed_coach TEXT NOT NULL,
        freed_berth_number TEXT NOT NULL,
        promoted_pnr TEXT NOT NULL,
        promoted_passenger_id INTEGER NOT NULL,
        previous_status TEXT NOT NULL,
        new_status TEXT NOT NULL,
        refund_processed REAL NOT NULL
    );
    """)

    # Views
    cursor.execute("""
    CREATE VIEW vw_pnr_complete_status AS
    SELECT 
        pb.pnr_number,
        pb.journey_date,
        t.train_number,
        t.train_name,
        pb.boarding_station,
        pb.destination_station,
        pb.class_code,
        pb.quota_type,
        pb.overall_status,
        tp.passenger_name,
        tp.age,
        tp.gender,
        tp.current_status,
        tp.allocated_coach,
        tp.allocated_berth_number,
        tp.allocated_berth_type,
        tp.rac_or_wl_number,
        pb.total_fare_paid
    FROM pnr_bookings pb
    JOIN trains t ON t.train_number = pb.train_number
    JOIN ticket_passengers tp ON tp.pnr_number = pb.pnr_number;
    """)

    cursor.execute("""
    CREATE VIEW vw_railway_revenue_analytics AS
    SELECT 
        t.train_number,
        t.train_name,
        t.train_type,
        COUNT(DISTINCT pb.pnr_number) AS total_bookings,
        SUM(pb.total_fare_paid) AS gross_revenue,
        SUM(pt.refund_amount) AS total_refunds_issued,
        (SUM(pb.total_fare_paid) - SUM(pt.refund_amount)) AS net_revenue
    FROM trains t
    LEFT JOIN pnr_bookings pb ON pb.train_number = t.train_number
    LEFT JOIN payment_transactions pt ON pt.pnr_number = pb.pnr_number
    GROUP BY t.train_number, t.train_name, t.train_type;
    """)

    # Seed Data Insertion
    stations_data = [
        ('MAS', 'MGR Chennai Central', 'SR', 'Chennai', 'Tamil Nadu', 12, 13.0827, 80.2707),
        ('SBC', 'KSR Bengaluru City', 'SWR', 'Bengaluru', 'Karnataka', 10, 12.9716, 77.5946),
        ('MYS', 'Mysuru Junction', 'SWR', 'Mysuru', 'Karnataka', 6, 12.2958, 76.6394),
        ('YPR', 'Yesvantpur Junction', 'SWR', 'Bengaluru', 'Karnataka', 6, 13.0240, 77.5500),
        ('NDLS', 'New Delhi', 'NR', 'New Delhi', 'Delhi', 16, 28.6139, 77.2090),
        ('CSMT', 'Mumbai CSMT', 'CR', 'Mumbai', 'Maharashtra', 18, 18.9402, 72.8356)
    ]
    cursor.executemany("INSERT INTO stations VALUES (?,?,?,?,?,?,?,?)", stations_data)

    trains_data = [
        (20607, 'MAS-MYS Vande Bharat Express', 'Vande_Bharat', '1111101', 1, 85.5),
        (12028, 'SBC-MAS Shatabdi Express', 'Shatabdi', '1111110', 1, 78.0),
        (12627, 'Karnataka Express', 'Superfast', '1111111', 0, 65.0),
        (22691, 'Bengaluru Rajdhani Express', 'Rajdhani', '1111111', 1, 82.0)
    ]
    cursor.executemany("INSERT INTO trains VALUES (?,?,?,?,?,?)", trains_data)

    stops_data = [
        (20607, 'MAS', 1, None, '05:50:00', 0, 0, 1, 2),
        (20607, 'SBC', 2, '10:15:00', '10:20:00', 5, 360, 1, 7),
        (20607, 'MYS', 3, '12:20:00', None, 0, 496, 1, 1),
        (12028, 'SBC', 1, None, '06:00:00', 0, 0, 1, 7),
        (12028, 'MAS', 2, '11:00:00', None, 0, 360, 1, 1)
    ]
    cursor.executemany("INSERT INTO train_route_stops (train_number, station_code, stop_sequence_number, arrival_time, departure_time, halt_minutes, distance_from_origin_km, day_of_journey, platform_number) VALUES (?,?,?,?,?,?,?,?,?)", stops_data)

    coaches_data = [
        (20607, 1, 'C1', 'CC', 78),
        (20607, 2, 'C2', 'CC', 78),
        (20607, 3, 'E1', 'EC', 52),
        (22691, 1, 'B1', '2A', 54)
    ]
    cursor.executemany("INSERT INTO train_coaches (train_number, coach_position, coach_designator, class_code, total_berths) VALUES (?,?,?,?,?)", coaches_data)

    berths_data = [
        (1, 1, 'LB', 1, 0),
        (1, 2, 'WS', 0, 0),
        (1, 15, 'WS', 0, 0),
        (1, 20, 'WS', 0, 0),
        (1, 25, 'WS', 0, 0),
        (1, 30, 'LB', 1, 0)
    ]
    cursor.executemany("INSERT INTO berths_inventory (coach_id, berth_number, berth_type, is_senior_citizen_quota, is_ladies_quota) VALUES (?,?,?,?,?)", berths_data)

    users_data = [
        ('Rajesh Kumar', 'rajesh@example.com', '9876543210', '1985-06-15', 'Male', 1, 'None'),
        ('Suresh Reddy', 'suresh@example.com', '9876543211', '1958-03-20', 'Male', 1, 'Senior_Citizen'),
        ('Amit Patel', 'amit@example.com', '9876543212', '1995-11-10', 'Male', 1, 'None'),
        ('Arun Kumar', 'arun@example.com', '9876543214', '1991-04-12', 'Male', 1, 'None')
    ]
    cursor.executemany("INSERT INTO passengers_users (full_name, email, phone, dob, gender, kyc_verified, concession_type) VALUES (?,?,?,?,?,?,?)", users_data)

    rules_data = [
        ('Vande_Bharat', 'CC', 1.40, 40.0, 45.0, 30.0, 5.0),
        ('Vande_Bharat', 'EC', 2.50, 60.0, 75.0, 30.0, 5.0),
        ('Shatabdi', 'CC', 1.30, 40.0, 45.0, 30.0, 5.0),
        ('Rajdhani', '2A', 1.80, 50.0, 45.0, 30.0, 5.0)
    ]
    cursor.executemany("INSERT INTO fare_rules (train_type, class_code, base_rate_per_km, reservation_charge, superfast_surcharge, tatkal_surcharge_pct, gst_pct) VALUES (?,?,?,?,?,?,?)", rules_data)

    bookings_data = [
        ('2345678901', 1, 20607, '2026-11-12', 'MAS', 'MYS', 1, 3, 'CC', 'GN', 'CONFIRMED', 950.0, 0),
        ('2345678902', 2, 22691, '2026-11-12', 'SBC', 'NDLS', 1, 3, '2A', 'SS', 'CONFIRMED', 2050.0, 0),
        ('2345678903', 3, 20607, '2026-11-12', 'MAS', 'SBC', 1, 2, 'CC', 'GN', 'PARTIAL', 1300.0, 0),
        ('2345678904', 1, 20607, '2026-11-12', 'SBC', 'MYS', 2, 3, 'CC', 'GN', 'WAITLISTED', 550.0, 0),
        ('2345678905', 4, 20607, '2026-11-12', 'MAS', 'MYS', 1, 3, 'CC', 'GN', 'CONFIRMED', 950.0, 0)
    ]
    cursor.executemany("INSERT INTO pnr_bookings (pnr_number, user_id, train_number, journey_date, boarding_station, destination_station, from_stop_seq, to_stop_seq, class_code, quota_type, overall_status, total_fare_paid, chart_prepared) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)", bookings_data)

    passengers_data = [
        ('2345678901', 'Rajesh Kumar', 39, 'Male', 'WS', 'CNF', 'CNF', 'C1', '15', 'WS', None, 950.0),
        ('2345678902', 'Suresh Reddy', 66, 'Male', 'LB', 'CNF', 'CNF', 'B1', '1', 'LB', None, 1230.0),
        ('2345678902', 'Lakshmi Iyer', 62, 'Female', 'LB', 'CNF', 'CNF', 'B1', '2', 'LB', None, 820.0),
        ('2345678903', 'Amit Patel', 29, 'Male', 'WS', 'CNF', 'CNF', 'C1', '20', 'WS', None, 650.0),
        ('2345678903', 'Sneha Desai', 32, 'Female', 'WS', 'RAC', 'RAC', None, None, None, 1, 650.0),
        ('2345678904', 'Karthik Menon', 22, 'Male', 'WS', 'WL', 'WL', None, None, None, 1, 550.0),
        ('2345678905', 'Arun Kumar', 33, 'Male', 'WS', 'CNF', 'CNF', 'C1', '25', 'WS', None, 950.0)
    ]
    cursor.executemany("INSERT INTO ticket_passengers (pnr_number, passenger_name, age, gender, berth_preference, booking_status, current_status, allocated_coach, allocated_berth_number, allocated_berth_type, rac_or_wl_number, fare_component) VALUES (?,?,?,?,?,?,?,?,?,?,?,?)", passengers_data)

    locks_data = [
        (20607, '2026-11-12', 3, 1, 3, 1, 'BOOKED'),
        (20607, '2026-11-12', 4, 1, 2, 4, 'BOOKED'),
        (20607, '2026-11-12', 5, 1, 3, 7, 'BOOKED')
    ]
    cursor.executemany("INSERT INTO berth_segment_locks (train_number, journey_date, berth_id, from_stop_seq, to_stop_seq, ticket_passenger_id, lock_status) VALUES (?,?,?,?,?,?,?)", locks_data)

    payments_data = [
        ('2345678901', 'PG_2345678901', 'UPI', 950.0, 0, 'SUCCESS'),
        ('2345678902', 'PG_2345678902', 'Credit_Card', 2050.0, 0, 'SUCCESS'),
        ('2345678903', 'PG_2345678903', 'UPI', 1300.0, 0, 'SUCCESS'),
        ('2345678904', 'PG_2345678904', 'NetBanking', 550.0, 0, 'SUCCESS'),
        ('2345678905', 'PG_2345678905', 'UPI', 950.0, 0, 'SUCCESS')
    ]
    cursor.executemany("INSERT INTO payment_transactions (pnr_number, payment_gateway_ref, payment_method, amount_charged, refund_amount, payment_status) VALUES (?,?,?,?,?,?)", payments_data)

    conn.commit()
    conn.close()
    print(f"Successfully created and seeded SQLite database at {DB_FILE} with all 12 tables and views.")

if __name__ == "__main__":
    init_database()

