"""
Deterministic Academic Diagram Generator for RailCore 3.0
Generates textbook Chen-notation ER Diagram, Physical Relational Schema Diagram,
and System Architecture SVG + PNG files.
"""
import os
import subprocess

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIAG_DIR = os.path.join(BASE_DIR, "diagrams")
os.makedirs(DIAG_DIR, exist_ok=True)


def generate_er_svg() -> str:
    # Textbook Chen-notation ER Diagram on clean white background
    w, h = 1400, 920
    lines = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" style="background:#ffffff;font-family:Inter,Arial,sans-serif;">',
        '<defs><style>.ent{fill:#f8fafc;stroke:#0f172a;stroke-width:2}.rel{fill:#eff6ff;stroke:#1e3a8a;stroke-width:2}.attr{fill:#ffffff;stroke:#475569;stroke-width:1.4}.lbl{font-size:13px;font-weight:700;fill:#0f172a;text-anchor:middle;dominant-baseline:central}.rlbl{font-size:12px;font-weight:700;fill:#1e3a8a;text-anchor:middle;dominant-baseline:central}.albl{font-size:11px;fill:#334155;text-anchor:middle;dominant-baseline:central}.pk{text-decoration:underline;font-weight:700;fill:#0f172a}.card{font-size:12px;font-weight:700;fill:#0f766e}.edge{stroke:#334155;stroke-width:1.6;fill:none}.dbedge{stroke:#334155;stroke-width:4;fill:none}</style></defs>',
        '<text x="700" y="32" style="font-size:18px;font-weight:800;fill:#0f172a;text-anchor:middle;">RailCore — Conceptual ER Diagram (Chen Notation)</text>',
        '<text x="700" y="52" style="font-size:12px;fill:#64748b;text-anchor:middle;">Core Railway Reservation Workflow (Underlined = Primary Key | Double Line = Total Participation)</text>',
    ]

    def rect(x, y, rw, rh, label):
        lines.append(f'<rect class="ent" x="{x-rw/2}" y="{y-rh/2}" width="{rw}" height="{rh}" rx="3"/>')
        lines.append(f'<text class="lbl" x="{x}" y="{y}">{label}</text>')

    def diamond(x, y, dw, dh, label):
        pts = f"{x},{y-dh/2} {x+dw/2},{y} {x},{y+dh/2} {x-dw/2},{y}"
        lines.append(f'<polygon class="rel" points="{pts}"/>')
        lines.append(f'<text class="rlbl" x="{x}" y="{y}">{label}</text>')

    def oval(x, y, rx, ry, label, pk=False):
        lines.append(f'<ellipse class="attr" cx="{x}" cy="{y}" rx="{rx}" ry="{ry}"/>')
        cls = "albl pk" if pk else "albl"
        lines.append(f'<text class="{cls}" x="{x}" y="{y}">{label}</text>')

    def edge(x1, y1, x2, y2, card="", cx=0, cy=0, total=False):
        if total:
            lines.append(f'<line class="dbedge" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"/>')
            lines.append(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="#ffffff" stroke-width="1.5"/>')
        else:
            lines.append(f'<line class="edge" x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}"/>')
        if card:
            lines.append(f'<text class="card" x="{cx}" y="{cy}">{card}</text>')

    # Entities
    rect(200, 210, 140, 46, "USERS")
    rect(200, 500, 150, 46, "BOOKINGS")
    rect(680, 500, 190, 46, "BOOKING_PASSENGERS")
    rect(1160, 500, 180, 46, "SEAT_ALLOCATIONS")
    rect(200, 780, 150, 46, "PAYMENTS")
    rect(680, 210, 150, 46, "TRAIN_RUNS")
    rect(1160, 210, 140, 46, "TRAINS")
    rect(1160, 780, 140, 46, "BERTHS")
    rect(900, 780, 140, 46, "COACHES")
    rect(920, 100, 140, 46, "STATIONS")

    # Relationships
    diamond(200, 355, 130, 64, "MAKES")
    diamond(440, 500, 130, 64, "CONTAINS")
    diamond(925, 500, 140, 64, "OCCUPIES")
    diamond(200, 640, 140, 64, "SETTLED_BY")
    diamond(440, 355, 140, 64, "RESERVED_ON")
    diamond(920, 210, 140, 64, "OPERATES")
    diamond(1160, 640, 130, 64, "LOCKS")
    diamond(1030, 780, 110, 56, "HAS")
    diamond(1160, 100, 130, 56, "STOPS_AT")
    diamond(900, 355, 130, 56, "MARSHALS")

    # Connections + Cardinalities
    edge(200, 233, 200, 323, "1", 214, 280)
    edge(200, 387, 200, 477, "N", 214, 435)
    edge(275, 500, 375, 500, "1", 325, 488)
    edge(505, 500, 585, 500, "N", 545, 488, total=True)
    edge(775, 500, 855, 500, "1", 815, 488)
    edge(995, 500, 1070, 500, "N", 1030, 488)
    edge(200, 523, 200, 608, "1", 214, 565)
    edge(200, 672, 200, 757, "1", 214, 715, total=True)
    edge(250, 477, 390, 375, "N", 310, 415)
    edge(490, 335, 630, 233, "1", 565, 295)
    edge(755, 210, 850, 210, "N", 805, 198, total=True)
    edge(990, 210, 1090, 210, "1", 1040, 198)
    edge(1160, 523, 1160, 608, "N", 1175, 565)
    edge(1160, 672, 1160, 757, "1", 1175, 715)
    edge(970, 780, 975, 780)
    edge(1085, 780, 1090, 780)
    edge(990, 100, 1095, 100, "M", 1040, 88)
    edge(1160, 128, 1160, 187, "N", 1175, 160)
    edge(1110, 233, 945, 338, "1", 1040, 285)
    edge(900, 383, 900, 757, "N", 914, 620)

    # Key Attributes (Ovals) — spaced cleanly with zero overlap
    attr_defs = [
        (80, 150, 52, 18, "user_id", True, 160, 187),
        (200, 125, 48, 18, "email", False, 200, 187),
        (315, 150, 44, 18, "role", False, 240, 187),
        (75, 450, 62, 18, "pnr_number", True, 135, 485),
        (75, 550, 58, 18, "overall_status", False, 135, 515),
        (680, 415, 62, 18, "passenger_id", True, 680, 477),
        (680, 585, 62, 18, "current_status", False, 680, 523),
        (1290, 435, 60, 18, "allocation_id", True, 1220, 477),
        (1300, 565, 44, 18, "leg_seq", False, 1220, 523),
        (75, 780, 56, 18, "payment_id", True, 125, 780),
        (200, 860, 58, 18, "amount_paise", False, 200, 803),
        (600, 130, 48, 18, "run_id", True, 650, 187),
        (745, 130, 58, 18, "journey_date", False, 705, 187),
        (1300, 165, 62, 18, "train_number", True, 1230, 195),
        (1300, 250, 52, 18, "train_name", False, 1230, 225),
        (775, 100, 58, 18, "station_code", True, 850, 100),
        (1295, 780, 48, 18, "berth_id", True, 1230, 780),
        (770, 780, 48, 18, "coach_id", True, 830, 780),
    ]
    for ax, ay, rx, ry, lbl, pk, ex, ey in attr_defs:
        edge(ax, ay, ex, ey)
        oval(ax, ay, rx, ry, lbl, pk)

    lines.append('</svg>')
    return "\n".join(lines)


def generate_relational_schema_svg() -> str:
    # Rectangular table boxes grouped by domain with explicit PK/FK & directed arrows
    w, h = 1480, 980
    lines = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" style="background:#ffffff;font-family:Inter,Arial,sans-serif;">',
        '<defs>',
        '<marker id="arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M 0 1 L 10 5 L 0 9 z" fill="#1e3a8a"/></marker>',
        '<style>.grp{fill:#f8fafc;stroke:#cbd5e1;stroke-width:1.5;stroke-dasharray:5,4}.glbl{font-size:12px;font-weight:700;fill:#475569;text-transform:uppercase}.tbl{fill:#ffffff;stroke:#0f172a;stroke-width:1.6}.thdr{fill:#0f172a}.tname{font-size:12px;font-weight:700;fill:#ffffff;font-family:JetBrains Mono,monospace}.col{font-size:10.5px;fill:#1e293b;font-family:JetBrains Mono,monospace}.pk{font-weight:700;text-decoration:underline;fill:#0f172a}.fk{fill:#1d4ed8;font-weight:600}.arr{stroke:#1e3a8a;stroke-width:1.5;fill:none;marker-end:url(#arrow)}</style>',
        '</defs>',
        '<text x="740" y="30" style="font-size:18px;font-weight:800;fill:#0f172a;text-anchor:middle;">RailCore 3.0 — Physical Relational Schema Diagram (13 Tables)</text>',
        '<text x="740" y="50" style="font-size:12px;fill:#64748b;text-anchor:middle;">Underlined = Primary Key (PK) | Blue [FK] = Foreign Key | Directed Arrows: FK → Referenced PK</text>',
    ]

    # Logical Groups
    groups = [
        (30, 70, 440, 420, "1. Railway Infrastructure"),
        (510, 70, 450, 420, "2. Scheduling & Inventory"),
        (30, 520, 930, 430, "3. Reservations, Passengers & Segment Locks"),
        (1000, 70, 450, 880, "4. Users, Fare Rules, Payments & Audit"),
    ]
    for gx, gy, gw, gh, title in groups:
        lines.append(f'<rect class="grp" x="{gx}" y="{gy}" width="{gw}" height="{gh}" rx="8"/>')
        lines.append(f'<text class="glbl" x="{gx+12}" y="{gy+20}">{title}</text>')

    def draw_table(x, y, tw, name, cols):
        row_h = 17
        hdr_h = 26
        th = hdr_h + len(cols) * row_h + 8
        lines.append(f'<rect class="tbl" x="{x}" y="{y}" width="{tw}" height="{th}" rx="4"/>')
        lines.append(f'<rect class="thdr" x="{x}" y="{y}" width="{tw}" height="{hdr_h}" rx="4"/>')
        lines.append(f'<text class="tname" x="{x+10}" y="{y+17}">{name}</text>')
        for i, (cname, kind) in enumerate(cols):
            cy = y + hdr_h + 15 + i * row_h
            cls = "col pk" if "PK" in kind else ("col fk" if "FK" in kind else "col")
            lines.append(f'<text class="{cls}" x="{x+10}" y="{cy}">{cname}</text>')
            lines.append(f'<text style="font-size:9.5px;fill:#64748b;text-anchor:end;font-family:JetBrains Mono,monospace" x="{x+tw-10}" y="{cy}">{kind}</text>')
        return th

    # Group 1: Infrastructure
    draw_table(50, 105, 190, "stations", [
        ("station_code", "PK VARCHAR"), ("station_name", "NOT NULL"), ("railway_zone", "VARCHAR"),
        ("city / state", "VARCHAR"), ("num_platforms", "CHECK>0"), ("lat / lng", "REAL")
    ])
    draw_table(260, 105, 195, "trains", [
        ("train_number", "PK INT"), ("train_name", "NOT NULL"), ("train_type", "CHECK"),
        ("running_days_bitmask", "CHAR(7)"), ("is_dynamic_fare", "BOOL"), ("base_speed_kmph", "CHECK>0")
    ])
    draw_table(110, 285, 290, "train_route_stops", [
        ("route_stop_id", "PK INT"), ("train_number", "FK,UQ1"), ("station_code", "FK,UQ2"),
        ("stop_sequence_number", "UQ1"), ("arrival / departure", "TIME"), ("distance_from_origin_km", "REAL")
    ])

    # Group 2: Scheduling & Inventory
    draw_table(530, 105, 205, "train_runs", [
        ("run_id", "PK INT"), ("train_number", "FK,UQ1"), ("journey_date", "UQ1"),
        ("run_status", "CHECK"), ("rac_limit_per_class", "INT"), ("wl_limit_per_class", "INT")
    ])
    draw_table(755, 105, 190, "coaches", [
        ("coach_id", "PK INT"), ("train_number", "FK,UQ"), ("coach_position", "UQ"),
        ("coach_designator", "UQ"), ("class_code", "CHECK"), ("total_berths", "INT")
    ])
    draw_table(630, 290, 230, "berths", [
        ("berth_id", "PK INT"), ("coach_id", "FK,UQ1"), ("berth_number", "UQ1"),
        ("berth_type", "CHECK"), ("is_senior_quota", "BOOL"), ("is_ladies_quota", "BOOL")
    ])

    # Group 3: Reservations
    draw_table(50, 560, 260, "bookings", [
        ("pnr_number", "PK CHAR(10)"), ("user_id", "FK"), ("run_id", "FK"),
        ("boarding_station", "FK"), ("destination_station", "FK"), ("from_stop_seq / to_stop_seq", "CHECK<"),
        ("class_code / quota_type", "CHECK"), ("overall_status", "CHECK"), ("total_fare_paise", "INT"), ("idempotency_key", "UNIQUE")
    ])
    draw_table(355, 560, 275, "booking_passengers", [
        ("passenger_id", "PK INT"), ("pnr_number", "FK CASCADE"), ("passenger_name", "NOT NULL"),
        ("age / gender", "CHECK"), ("booking_status", "CNF|RAC|WL"), ("current_status", "CNF|RAC|WL|CAN"),
        ("allocated_berth_id", "FK NULL"), ("rac_or_wl_number", "INT"), ("fare_paise", "INT")
    ])
    draw_table(675, 560, 265, "seat_allocations", [
        ("allocation_id", "PK INT"), ("run_id", "FK,UQ*"), ("berth_id", "FK,UQ*"),
        ("leg_seq", "UQ*"), ("passenger_id", "FK CASCADE"), ("status", "BOOKED|RELEASED")
    ])
    lines.append('<text style="font-size:10.5px;fill:#0f766e;font-weight:700;" x="675" y="725">* Partial Unique Index: uq_active_seat_leg(run_id, berth_id, leg_seq) WHERE status=\'BOOKED\'</text>')

    # Group 4: Users, Fares, Payments, Audit
    draw_table(1025, 105, 400, "users", [
        ("user_id", "PK INT"), ("full_name / email", "UNIQUE"), ("password_hash", "PBKDF2"),
        ("role", "PASSENGER|TEACHER_ADMIN"), ("auth_provider", "LOCAL|GOOGLE_OAUTH"), ("phone / dob / gender", "UNIQUE")
    ])
    draw_table(1025, 275, 400, "fare_rules", [
        ("rule_id", "PK INT"), ("train_type / class_code", "UNIQUE"), ("base_rate_paise_per_km", "INT"),
        ("reservation / superfast_paise", "INT"), ("tatkal_surcharge_pct / gst_pct", "INT")
    ])
    draw_table(1025, 440, 400, "payments", [
        ("payment_id", "PK INT"), ("pnr_number", "FK CASCADE"), ("gateway_ref", "UNIQUE"),
        ("payment_method", "CHECK"), ("amount_paise / refund_paise", "INT"), ("payment_status", "CHECK")
    ])
    draw_table(1025, 620, 400, "promotion_audit_logs", [
        ("audit_id", "PK INT"), ("event_timestamp", "DEFAULT NOW"), ("run_id", "FK"),
        ("cancelled_pnr / cancelled_passenger_id", "NOT NULL"), ("freed_berth_id", "INT"),
        ("promoted_pnr / promoted_passenger_id", "NULLABLE"), ("previous_status -> new_status", "VARCHAR"), ("refund_paise / notes", "INT/TEXT")
    ])

    # Directed FK Arrows
    arrows = [
        (230, 326, 260, 140),   # train_route_stops.train_number -> trains
        (110, 343, 100, 235),   # train_route_stops.station_code -> stations
        (530, 140, 455, 140),   # train_runs.train_number -> trains
        (755, 140, 455, 125),   # coaches.train_number -> trains
        (745, 330, 820, 235),   # berths.coach_id -> coaches
        (355, 600, 310, 600),   # booking_passengers.pnr_number -> bookings
        (675, 650, 630, 600),   # seat_allocations.passenger_id -> booking_passengers
        (800, 560, 750, 420),   # seat_allocations.berth_id -> berths
        (675, 580, 630, 235),   # seat_allocations.run_id -> train_runs
        (180, 560, 560, 235),   # bookings.run_id -> train_runs
        (1025, 480, 310, 580),  # payments.pnr_number -> bookings
        (1025, 675, 735, 140),  # audit.run_id -> train_runs
    ]
    for x1, y1, x2, y2 in arrows:
        lines.append(f'<path class="arr" d="M {x1} {y1} L {x2} {y2}"/>')

    lines.append('</svg>')
    return "\n".join(lines)


def generate_architecture_svg() -> str:
    w, h = 1100, 420
    lines = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" style="background:#ffffff;font-family:Inter,Arial,sans-serif;">',
        '<defs><marker id="ar" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto"><path d="M 0 1 L 10 5 L 0 9 z" fill="#0f172a"/></marker></defs>',
        '<text x="550" y="34" style="font-size:17px;font-weight:800;fill:#0f172a;text-anchor:middle;">RailCore 3.0 — Three-Tier System Architecture</text>',
        '<rect x="40" y="80" width="280" height="270" rx="10" fill="#f8fafc" stroke="#0f172a" stroke-width="2"/>',
        '<text x="180" y="110" style="font-size:14px;font-weight:700;fill:#0f172a;text-anchor:middle;">1. Presentation Layer</text>',
        '<text x="180" y="145" style="font-size:12px;fill:#334155;text-anchor:middle;">Passenger Portal (Search, Book, PNR)</text>',
        '<text x="180" y="175" style="font-size:12px;fill:#334155;text-anchor:middle;">Admin Workspace (CRUD, Charts)</text>',
        '<text x="180" y="205" style="font-size:12px;fill:#334155;text-anchor:middle;">3-Panel SQL Studio</text>',
        '<text x="180" y="235" style="font-size:12px;fill:#334155;text-anchor:middle;">DBMS Lab &amp; Concurrency Demo</text>',
        '<text x="180" y="315" style="font-size:11px;fill:#0f766e;font-weight:600;text-anchor:middle;">HTML5 / Tailwind / sql.js WASM</text>',

        '<rect x="410" y="80" width="280" height="270" rx="10" fill="#eff6ff" stroke="#1e3a8a" stroke-width="2"/>',
        '<text x="550" y="110" style="font-size:14px;font-weight:700;fill:#1e3a8a;text-anchor:middle;">2. Application &amp; Auth API</text>',
        '<text x="550" y="145" style="font-size:12px;fill:#1e293b;text-anchor:middle;">FastAPI REST Services</text>',
        '<text x="550" y="175" style="font-size:12px;fill:#1e293b;text-anchor:middle;">HMAC Token &amp; OAuth Demo Auth</text>',
        '<text x="550" y="205" style="font-size:12px;fill:#1e293b;text-anchor:middle;">RBAC (Public / Passenger / Teacher)</text>',
        '<text x="550" y="235" style="font-size:12px;fill:#1e293b;text-anchor:middle;">Idempotency &amp; Multi-Thread Test</text>',
        '<text x="550" y="315" style="font-size:11px;fill:#1d4ed8;font-weight:600;text-anchor:middle;">Python 3.11 / FastAPI / Uvicorn</text>',

        '<rect x="780" y="80" width="280" height="270" rx="10" fill="#f0fdf4" stroke="#15803d" stroke-width="2"/>',
        '<text x="920" y="110" style="font-size:14px;font-weight:700;fill:#15803d;text-anchor:middle;">3. Relational Database Engine</text>',
        '<text x="920" y="145" style="font-size:12px;fill:#14532d;text-anchor:middle;">13 Normalized Tables + 4 Views</text>',
        '<text x="920" y="175" style="font-size:12px;fill:#14532d;text-anchor:middle;">uq_active_seat_leg Partial Index</text>',
        '<text x="920" y="205" style="font-size:12px;fill:#14532d;text-anchor:middle;">Auto-Promotion Triggers</text>',
        '<text x="920" y="235" style="font-size:12px;fill:#14532d;text-anchor:middle;">Isolated DDL Sandbox DB</text>',
        '<text x="920" y="315" style="font-size:11px;fill:#15803d;font-weight:600;text-anchor:middle;">SQLite 3 / PostgreSQL 14+ Ready</text>',

        '<line x1="320" y1="215" x2="405" y2="215" stroke="#0f172a" stroke-width="2" marker-end="url(#ar)"/>',
        '<line x1="690" y1="215" x2="775" y2="215" stroke="#0f172a" stroke-width="2" marker-end="url(#ar)"/>',
        '</svg>'
    ]
    return "\n".join(lines)


def render_png_with_chrome(svg_path: str, png_path: str, width: int, height: int):
    chrome = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
    if not os.path.exists(chrome):
        return False
    url = "file:///" + svg_path.replace("\\", "/")
    cmd = [
        chrome,
        "--headless=new",
        "--no-sandbox",
        "--disable-gpu",
        f"--window-size={width},{height}",
        f"--screenshot={png_path}",
        url,
    ]
    subprocess.run(cmd, check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    return True


if __name__ == "__main__":
    er_svg = os.path.join(DIAG_DIR, "ER_Diagram.svg")
    rel_svg = os.path.join(DIAG_DIR, "Relational_Schema.svg")
    arch_svg = os.path.join(DIAG_DIR, "Architecture.svg")

    with open(er_svg, "w", encoding="utf-8") as f:
        f.write(generate_er_svg())
    with open(rel_svg, "w", encoding="utf-8") as f:
        f.write(generate_relational_schema_svg())
    with open(arch_svg, "w", encoding="utf-8") as f:
        f.write(generate_architecture_svg())

    render_png_with_chrome(er_svg, os.path.join(DIAG_DIR, "ER_Diagram.png"), 1420, 960)
    render_png_with_chrome(rel_svg, os.path.join(DIAG_DIR, "Relational_Schema.png"), 1500, 1020)
    print("Generated ER_Diagram.svg/png, Relational_Schema.svg/png, and Architecture.svg")
