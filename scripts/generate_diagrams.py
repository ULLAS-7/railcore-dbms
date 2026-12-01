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
    # Textbook Chen-notation ER Diagram with ALL 13 Entities matching database/schema.sql 1-to-1
    w, h = 1640, 1080
    lines = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" style="background:#ffffff;font-family:Inter,Arial,sans-serif;">',
        '<defs><style>.ent{fill:#f8fafc;stroke:#0f172a;stroke-width:2}.rel{fill:#eff6ff;stroke:#1e3a8a;stroke-width:2}.attr{fill:#ffffff;stroke:#475569;stroke-width:1.4}.lbl{font-size:12.5px;font-weight:700;fill:#0f172a;text-anchor:middle;dominant-baseline:central}.rlbl{font-size:11.5px;font-weight:700;fill:#1e3a8a;text-anchor:middle;dominant-baseline:central}.albl{font-size:10.5px;fill:#334155;text-anchor:middle;dominant-baseline:central}.pk{text-decoration:underline;font-weight:700;fill:#0f172a}.card{font-size:12px;font-weight:700;fill:#0f766e}.edge{stroke:#334155;stroke-width:1.6;fill:none}.dbedge{stroke:#334155;stroke-width:4;fill:none}</style></defs>',
        '<text x="820" y="32" style="font-size:18px;font-weight:800;fill:#0f172a;text-anchor:middle;">RailCore 3.0 — Complete Conceptual ER Diagram (Chen Notation — All 13 Entities)</text>',
        '<text x="820" y="52" style="font-size:12px;fill:#64748b;text-anchor:middle;">Underlined = Primary Key | Double Line = Total Participation | Matches all 13 Physical Tables 1-to-1</text>',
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

    # 13 Entities (Clean Grid, Zero Overlaps)
    rect(210, 260, 130, 44, "USERS")
    rect(210, 560, 145, 44, "BOOKINGS")
    rect(210, 880, 145, 44, "PAYMENTS")
    rect(680, 560, 185, 44, "BOOKING_PASSENGERS")
    rect(1140, 560, 170, 44, "SEAT_ALLOCATIONS")
    rect(680, 280, 145, 44, "TRAIN_RUNS")
    rect(1260, 280, 135, 44, "TRAINS")
    rect(820, 115, 135, 44, "STATIONS")
    rect(1140, 115, 175, 44, "TRAIN_ROUTE_STOPS")
    rect(1510, 115, 140, 44, "FARE_RULES")
    rect(500, 115, 200, 44, "PROMOTION_AUDIT_LOGS")
    rect(1140, 880, 135, 44, "BERTHS")
    rect(1440, 880, 135, 44, "COACHES")

    # Relationships
    diamond(210, 410, 120, 58, "MAKES")
    diamond(210, 720, 130, 58, "SETTLED_BY")
    diamond(445, 560, 125, 58, "CONTAINS")
    diamond(915, 560, 130, 58, "OCCUPIES")
    diamond(445, 420, 135, 58, "RESERVED_ON")
    diamond(970, 280, 130, 58, "OPERATES")
    diamond(980, 115, 110, 52, "AT_STOP")
    diamond(1260, 195, 120, 52, "FOLLOWS")
    diamond(1450, 280, 120, 52, "PRICES")
    diamond(590, 200, 115, 52, "AUDITS")
    diamond(1140, 720, 120, 58, "LOCKS")
    diamond(1290, 880, 100, 52, "HAS")
    diamond(1440, 460, 125, 56, "MARSHALS")

    # Connections + Cardinalities
    edge(210, 282, 210, 381, "1", 224, 330)
    edge(210, 439, 210, 538, "N", 224, 490)
    edge(210, 582, 210, 691, "1", 224, 635)
    edge(210, 749, 210, 858, "1", 224, 805, total=True)
    edge(283, 560, 382, 560, "1", 332, 546)
    edge(508, 560, 587, 560, "N", 548, 546, total=True)
    edge(773, 560, 850, 560, "1", 812, 546)
    edge(980, 560, 1055, 560, "N", 1018, 546)
    edge(265, 538, 400, 438, "N", 325, 475)
    edge(490, 402, 625, 302, "1", 565, 362)
    edge(753, 280, 905, 280, "N", 825, 266, total=True)
    edge(1035, 280, 1192, 280, "1", 1115, 266)
    edge(888, 115, 925, 115, "1", 906, 101)
    edge(1035, 115, 1052, 115, "N", 1044, 101)
    edge(1180, 137, 1235, 178, "N", 1218, 150)
    edge(1260, 221, 1260, 258, "1", 1274, 240)
    edge(1510, 137, 1475, 258, "1", 1502, 200)
    edge(1390, 280, 1328, 280, "N", 1360, 266)
    edge(535, 137, 570, 178, "N", 542, 165)
    edge(625, 218, 665, 258, "1", 655, 230)
    edge(1140, 582, 1140, 691, "N", 1155, 635)
    edge(1140, 749, 1140, 858, "1", 1155, 805)
    edge(1208, 880, 1240, 880, "N", 1222, 864)
    edge(1340, 880, 1372, 880, "1", 1356, 864)
    edge(1300, 302, 1440, 432, "1", 1385, 355)
    edge(1440, 488, 1440, 858, "N", 1455, 670)

    # Key Attributes (Ovals) — generous spacing, zero overlap
    attr_defs = [
        (95, 175, 50, 17, "user_id", True, 170, 238),
        (210, 155, 45, 17, "email", False, 210, 238),
        (320, 175, 40, 17, "role", False, 250, 238),
        (80, 505, 60, 17, "pnr_number", True, 138, 545),
        (80, 615, 56, 17, "overall_status", False, 138, 575),
        (680, 465, 60, 17, "passenger_id", True, 680, 538),
        (680, 655, 60, 17, "current_status", False, 680, 582),
        (1275, 490, 58, 17, "allocation_id", True, 1195, 538),
        (1275, 630, 44, 17, "leg_seq", False, 1195, 582),
        (80, 880, 54, 17, "payment_id", True, 138, 880),
        (210, 970, 56, 17, "amount_paise", False, 210, 902),
        (725, 365, 45, 17, "run_id", True, 695, 302),
        (835, 365, 56, 17, "journey_date", False, 735, 302),
        (1205, 365, 60, 17, "train_number", True, 1235, 302),
        (1315, 405, 52, 17, "train_name", False, 1275, 302),
        (820, 200, 58, 17, "station_code", True, 820, 137),
        (1140, 200, 58, 17, "route_stop_id", True, 1140, 137),
        (1585, 195, 44, 17, "rule_id", True, 1540, 137),
        (330, 115, 44, 17, "audit_id", True, 400, 115),
        (1140, 970, 46, 17, "berth_id", True, 1140, 902),
        (1440, 970, 46, 17, "coach_id", True, 1440, 902),
    ]
    for ax, ay, rx, ry, lbl, pk, ex, ey in attr_defs:
        edge(ax, ay, ex, ey)
        oval(ax, ay, rx, ry, lbl, pk)

    lines.append('</svg>')
    return "\n".join(lines)


def generate_relational_schema_svg() -> str:
    from xml.sax.saxutils import escape as xml_esc
    # Rectangular table boxes grouped by domain with explicit PK/FK & directed arrows
    w, h = 1520, 990
    lines = [
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}" style="background:#ffffff;font-family:Inter,Arial,sans-serif;">',
        '<defs>',
        '<marker id="arrow" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M 0 1 L 10 5 L 0 9 z" fill="#1d4ed8"/></marker>',
        '<style>.grp{fill:#f8fafc;stroke:#cbd5e1;stroke-width:1.5;stroke-dasharray:5,4}.glbl{font-size:12px;font-weight:700;fill:#475569;text-transform:uppercase}.tbl{fill:#ffffff;stroke:#0f172a;stroke-width:1.6}.thdr{fill:#0b1f3a}.tname{font-size:12px;font-weight:700;fill:#ffffff;font-family:JetBrains Mono,monospace}.col{font-size:10.5px;fill:#1e293b;font-family:JetBrains Mono,monospace}.pk{font-weight:700;text-decoration:underline;fill:#0f172a}.fk{fill:#1d4ed8;font-weight:600}.arr{stroke:#1d4ed8;stroke-width:1.4;fill:none;opacity:0.8;marker-end:url(#arrow)}</style>',
        '</defs>',
        '<text x="760" y="30" style="font-size:18px;font-weight:800;fill:#0f172a;text-anchor:middle;">RailCore 3.0 — Physical Relational Schema Diagram (13 Tables)</text>',
        '<text x="760" y="50" style="font-size:12px;fill:#64748b;text-anchor:middle;">Underlined = Primary Key (PK) | Blue = Foreign Key (FK) | Directed Arrows: FK → Referenced PK</text>',
    ]

    # Logical Groups (with xml_esc!)
    groups = [
        (25, 70, 455, 420, "1. Railway Infrastructure"),
        (510, 70, 470, 420, "2. Scheduling & Inventory"),
        (25, 520, 955, 445, "3. Reservations, Passengers & Segment Locks"),
        (1010, 70, 485, 895, "4. Users, Fare Rules, Payments & Audit"),
    ]
    for gx, gy, gw, gh, title in groups:
        lines.append(f'<rect class="grp" x="{gx}" y="{gy}" width="{gw}" height="{gh}" rx="8"/>')
        lines.append(f'<text class="glbl" x="{gx+12}" y="{gy+20}">{xml_esc(title)}</text>')

    def draw_table(x, y, tw, name, cols):
        row_h = 17
        hdr_h = 26
        th = hdr_h + len(cols) * row_h + 8
        lines.append(f'<rect class="tbl" x="{x}" y="{y}" width="{tw}" height="{th}" rx="4"/>')
        lines.append(f'<rect class="thdr" x="{x}" y="{y}" width="{tw}" height="{hdr_h}" rx="4"/>')
        lines.append(f'<text class="tname" x="{x+10}" y="{y+17}">{xml_esc(name)}</text>')
        for i, (cname, kind) in enumerate(cols):
            cy = y + hdr_h + 15 + i * row_h
            cls = "col pk" if "PK" in kind else ("col fk" if "FK" in kind else "col")
            lines.append(f'<text class="{cls}" x="{x+10}" y="{cy}">{xml_esc(cname)}</text>')
            lines.append(f'<text style="font-size:9.5px;fill:#64748b;text-anchor:end;font-family:JetBrains Mono,monospace" x="{x+tw-10}" y="{cy}">{xml_esc(kind)}</text>')
        return th

    # Group 1: Infrastructure
    draw_table(45, 105, 195, "stations", [
        ("station_code", "PK VARCHAR"), ("station_name", "NOT NULL"), ("railway_zone", "VARCHAR"),
        ("city / state", "VARCHAR"), ("num_platforms", "CHECK>0"), ("lat / lng", "REAL")
    ])
    draw_table(265, 105, 195, "trains", [
        ("train_number", "PK INT"), ("train_name", "NOT NULL"), ("train_type", "CHECK"),
        ("running_days_bitmask", "CHAR(7)"), ("is_dynamic_fare", "BOOL"), ("base_speed_kmph", "CHECK>0")
    ])
    draw_table(105, 290, 300, "train_route_stops", [
        ("route_stop_id", "PK INT"), ("train_number", "FK,UQ1"), ("station_code", "FK,UQ2"),
        ("stop_sequence_number", "UQ1"), ("arrival / departure", "TIME"), ("distance_from_origin_km", "REAL")
    ])

    # Group 2: Scheduling & Inventory
    draw_table(530, 105, 210, "train_runs", [
        ("run_id", "PK INT"), ("train_number", "FK,UQ1"), ("journey_date", "UQ1"),
        ("run_status", "CHECK"), ("rac_limit_per_class", "INT"), ("wl_limit_per_class", "INT")
    ])
    draw_table(765, 105, 195, "coaches", [
        ("coach_id", "PK INT"), ("train_number", "FK,UQ"), ("coach_position", "UQ"),
        ("coach_designator", "UQ"), ("class_code", "CHECK"), ("total_berths", "INT")
    ])
    draw_table(635, 290, 240, "berths", [
        ("berth_id", "PK INT"), ("coach_id", "FK,UQ1"), ("berth_number", "UQ1"),
        ("berth_type", "CHECK"), ("is_senior_quota", "BOOL"), ("is_ladies_quota", "BOOL")
    ])

    # Group 3: Reservations
    draw_table(45, 560, 265, "bookings", [
        ("pnr_number", "PK CHAR(10)"), ("user_id", "FK"), ("run_id", "FK"),
        ("boarding_station", "FK"), ("destination_station", "FK"), ("from_stop_seq / to_stop_seq", "CHECK<"),
        ("class_code / quota_type", "CHECK"), ("overall_status", "CHECK"), ("total_fare_paise", "INT"), ("idempotency_key", "UNIQUE")
    ])
    draw_table(350, 560, 285, "booking_passengers", [
        ("passenger_id", "PK INT"), ("pnr_number", "FK CASCADE"), ("passenger_name", "NOT NULL"),
        ("age / gender", "CHECK"), ("booking_status", "CNF|RAC|WL"), ("current_status", "CNF|RAC|WL|CAN"),
        ("allocated_berth_id", "FK NULL"), ("rac_or_wl_number", "INT"), ("fare_paise", "INT")
    ])
    draw_table(675, 560, 280, "seat_allocations", [
        ("allocation_id", "PK INT"), ("run_id", "FK,UQ*"), ("berth_id", "FK,UQ*"),
        ("leg_seq", "UQ*"), ("passenger_id", "FK CASCADE"), ("status", "BOOKED|RELEASED")
    ])
    lines.append('<text style="font-size:10px;fill:#0f766e;font-weight:700;" x="675" y="722">* Partial Unique Index: uq_active_seat_leg</text>')
    lines.append('<text style="font-size:9.5px;fill:#0f766e;" x="675" y="736">(run_id, berth_id, leg_seq) WHERE status=\'BOOKED\'</text>')

    # Group 4: Users, Fares, Payments, Audit
    draw_table(1035, 105, 435, "users", [
        ("user_id", "PK INT"), ("full_name / email", "UNIQUE"), ("password_hash", "PBKDF2"),
        ("role", "PASSENGER|TEACHER_ADMIN"), ("auth_provider", "LOCAL|GOOGLE_OAUTH"), ("phone / dob / gender", "UNIQUE")
    ])
    draw_table(1035, 275, 435, "fare_rules", [
        ("rule_id", "PK INT"), ("train_type / class_code", "UNIQUE"), ("base_rate_paise_per_km", "INT"),
        ("reservation / superfast_paise", "INT"), ("tatkal_surcharge_pct / gst_pct", "INT")
    ])
    draw_table(1035, 440, 435, "payments", [
        ("payment_id", "PK INT"), ("pnr_number", "FK CASCADE"), ("gateway_ref", "UNIQUE"),
        ("payment_method", "CHECK"), ("amount_paise / refund_paise", "INT"), ("payment_status", "CHECK")
    ])
    draw_table(1035, 620, 435, "promotion_audit_logs", [
        ("audit_id", "PK INT"), ("event_timestamp", "DEFAULT NOW"), ("run_id", "FK"),
        ("cancelled_pnr / cancelled_passenger_id", "NOT NULL"), ("freed_berth_id", "INT"),
        ("promoted_pnr / promoted_passenger_id", "NULLABLE"), ("previous_status -> new_status", "VARCHAR"), ("refund_paise / notes", "INT/TEXT")
    ])

    # Directed FK Arrows (clean paths)
    arrows = [
        "M 235 335 L 265 140",                      # train_route_stops.train_number -> trains
        "M 105 352 L 85 245",                       # train_route_stops.station_code -> stations
        "M 530 140 L 460 140",                      # train_runs.train_number -> trains
        "M 765 120 Q 610 85 460 120",               # coaches.train_number -> trains
        "M 755 290 L 820 245",                      # berths.coach_id -> coaches
        "M 350 605 L 310 605",                      # booking_passengers.pnr_number -> bookings
        "M 675 655 L 635 605",                      # seat_allocations.passenger_id -> booking_passengers
        "M 800 560 L 755 430",                      # seat_allocations.berth_id -> berths
        "M 675 585 Q 590 420 590 245",              # seat_allocations.run_id -> train_runs
        "M 180 560 Q 480 490 560 245",              # bookings.run_id -> train_runs
        "M 1035 485 Q 650 860 180 765",             # payments.pnr_number -> bookings
        "M 1035 675 Q 985 470 740 140",             # audit.run_id -> train_runs
    ]
    for path_d in arrows:
        lines.append(f'<path class="arr" d="{path_d}"/>')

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

    render_png_with_chrome(er_svg, os.path.join(DIAG_DIR, "ER_Diagram.png"), 1680, 1120)
    render_png_with_chrome(rel_svg, os.path.join(DIAG_DIR, "Relational_Schema.png"), 1560, 1040)
    print("Generated ER_Diagram.svg/png, Relational_Schema.svg/png, and Architecture.svg")
