"""
Generates the editable 10-slide PowerPoint presentation (presentation/RailCore_DBMS.pptx)
and Speaker Notes (presentation/Speaker_Notes.md) with a clean light theme.
"""
import os
from pptx import Presentation
from pptx.util import Inches, Pt
from pptx.dml.color import RGBColor
from pptx.enum.text import PP_ALIGN

BASE_DIR = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRES_DIR = os.path.join(BASE_DIR, "presentation")
DIAG_DIR = os.path.join(BASE_DIR, "diagrams")
os.makedirs(PRES_DIR, exist_ok=True)

NAVY = RGBColor(15, 23, 42)
BLUE = RGBColor(29, 78, 216)
TEAL = RGBColor(15, 118, 110)
SLATE = RGBColor(71, 85, 105)
LIGHT_BG = RGBColor(248, 250, 252)
WHITE = RGBColor(255, 255, 255)

SLIDES_DATA = [
    {
        "title": "RailCore — Railway Database Management System",
        "subtitle": "Segment-Aware Seat Allocation, ACID Concurrency & Trigger-Driven Waitlist Promotion",
        "bullets": [
            "Academic Topic: Railway Database Management System (Independent Prototype)",
            "Team: Student Candidate (Department of Computer Science & Engineering)",
            "Objective: Eliminate whole-route seat wastage and double-booking races via relational invariants",
            "Live Deployment: https://railcore-dbms.vercel.app | Branch: railcore-3.0",
        ],
        "notes": "Introduce RailCore as an academic relational database prototype inspired by multi-stop railway reservation systems. Emphasize that it uses real SQLite/PostgreSQL relational tables, partial unique indexes, and triggers rather than mocked arrays."
    },
    {
        "title": "Problem Statement & Objectives",
        "subtitle": "Why Naive CRUD Railway Projects Fail Under Real Constraints",
        "bullets": [
            "Whole-Route Seat Locking: Scalar seat counters lock seats for the entire trip, wasting intermediate legs.",
            "Concurrent Booking Conflicts: Simultaneous Tatkal-style requests cause double-booking without row/index locks.",
            "Manual Waitlist Updates: Cancelling a confirmed seat leaves RAC/WL passengers unpromoted without triggers.",
            "Objectives: 13-table normalized schema, route-leg uniqueness, real SQL Studio, and verified ACID tests.",
        ],
        "notes": "Explain the 3 core flaws of typical 4-table student projects and how RailCore's 4 objectives solve each directly inside the database layer."
    },
    {
        "title": "System Architecture",
        "subtitle": "Three-Tier Design with Dual Local & Edge SQL Execution",
        "bullets": [
            "Presentation Layer: Clean Light-Theme Passenger Portal, Admin Workspace & 3-Panel SQL Studio",
            "Application & Auth Layer: FastAPI REST API + PBKDF2/HMAC Auth + Google OAuth Demo + RBAC",
            "Database Layer: 13 Tables, 4 Views, 4 Triggers, Partial Unique Index uq_active_seat_leg",
            "Static Edge Compatibility: SQLite 3 WASM (sql.js) + IndexedDB persistence on Vercel",
        ],
        "notes": "Walk through the 3-tier flow: Passenger/Admin UI -> FastAPI/Auth API -> Relational Database. Mention how both local Python/SQLite and Vercel WASM execute the exact same schema.sql and triggers.sql."
    },
    {
        "title": "Conceptual ER Diagram (Chen Notation)",
        "subtitle": "Entities, Relationships, Underlined Keys & Cardinalities",
        "image": os.path.join(DIAG_DIR, "ER_Diagram.png"),
        "bullets": [
            "Core Entities: USERS, BOOKINGS, BOOKING_PASSENGERS, SEAT_ALLOCATIONS, TRAIN_RUNS, TRAINS, STATIONS",
            "Total Participation: Every BOOKING_PASSENGER belongs to a BOOKING; every TRAIN_RUN belongs to a TRAIN",
        ],
        "notes": "Point out standard Chen notation: rectangles for entities, diamonds for relationships, ovals for attributes with underlined primary keys, and 1:N / M:N cardinalities."
    },
    {
        "title": "Physical Relational Schema Diagram",
        "subtitle": "13 Normalized Tables with Directed PK/FK Referential Integrity",
        "image": os.path.join(DIAG_DIR, "Relational_Schema.png"),
        "bullets": [
            "Grouped into Infrastructure, Scheduling & Inventory, Reservations, and Payments & Audit",
            "ON DELETE CASCADE on child legs/passengers; ON DELETE RESTRICT prevents deleting referenced stations",
        ],
        "notes": "Highlight the distinction between the conceptual ER diagram (Slide 4) and this physical relational schema showing exact foreign-key arrows and composite keys."
    },
    {
        "title": "Normalization & Data Integrity",
        "subtitle": "Decomposing Raw Booking Data from 1NF to Verified BCNF",
        "bullets": [
            "1NF: Atomic columns; multi-passenger & multi-stop lists split into booking_passengers & train_route_stops",
            "2NF: Partial dependencies on composite keys eliminated (station_name moved to stations)",
            "3NF: Transitive dependencies removed (pricing rates moved to fare_rules; run status to train_runs)",
            "BCNF: Every determinant across all 13 tables is a candidate key (e.g., (train_number, coach_designator))",
        ],
        "notes": "Use one booking example to show how separating recurring train definitions from dated train_runs and fare_rules eliminates insertion, update, and deletion anomalies."
    },
    {
        "title": "SQL Implementation",
        "subtitle": "Joins, Aggregation, Views, Constraints & Triggers",
        "bullets": [
            "Joins & CTEs: Multi-stop timetable search & leg-level occupancy calculation",
            "Analytical Views: vw_pnr_complete_status, vw_station_display_board, vw_railway_revenue_analytics",
            "Triggers: trg_auto_promote_on_cancellation, trg_finalize_rac_promotion, trg_log_wl_to_rac",
            "Integer Paise Arithmetic: Exact currency math avoiding IEEE-754 floating-point drift",
        ],
        "notes": "Show that views, triggers, and constraints execute natively inside the relational database engine and can be inspected live in SQL Studio."
    },
    {
        "title": "Advanced Database Engineering",
        "subtitle": "Segment-Based Seat Allocation, Concurrency & Auto-Promotion",
        "bullets": [
            "Route-Leg Locking: MYS(1) -> SBC(2) -> KPD(3) -> MAS(4) splits into legs 1, 2, 3",
            "Seat 12 Reuse: Passenger A locks Leg 1; Passenger B shares Seat 12 on Legs 2 & 3",
            "Conflict Prevention: Partial unique index uq_active_seat_leg(run_id, berth_id, leg_seq) WHERE status='BOOKED'",
            "Trigger Cascade: Cancelling CNF frees legs -> promotes eligible RAC -> advances WL -> logs audit row",
        ],
        "notes": "Explain why route-leg uniqueness enforces correctness at the database engine level even under simultaneous concurrent transactions."
    },
    {
        "title": "Working Application & Verified Test Results",
        "subtitle": "8/8 Automated Pytest Integration & Concurrency Checks Passed",
        "bullets": [
            "Non-overlapping segment reuse: PASSED (Seat reused across MYS->SBC and SBC->MAS)",
            "Simultaneous overlapping concurrency: PASSED (1 committed, 1 rolled back by uq_active_seat_leg)",
            "Idempotency & repeated cancellation: PASSED (Duplicate booking replayed; 2nd cancel returned 409)",
            "SQL Studio Security & Rollback: PASSED (Public read-only blocked; ROLLBACK discarded DELETE; Sandbox isolated)",
        ],
        "notes": "Share only measured test outcomes from pytest (8 passed in 4.68s) and demonstrate live SQL Studio + Concurrency Experiment in the browser."
    },
    {
        "title": "Conclusion & Future Scope",
        "subtitle": "Reusable Segment-Aware Reservation Infrastructure",
        "bullets": [
            "Delivered a genuine, persistent relational DBMS with 13 tables, 4 views, 4 triggers, and 32+ queries",
            "Solved segment seat reuse, concurrent booking safety, and automated waitlist promotion",
            "Future Scope: PostgreSQL range exclusion constraints in cloud multi-region deployment",
            "Expandable to private intercity buses, metro shuttles, and multi-stop logistics networks",
        ],
        "notes": "Conclude by summarizing database correctness, startup-ready UX, and potential future applications across multi-stop transportation networks."
    }
]


def build_pptx():
    prs = Presentation()
    prs.slide_width = Inches(13.333)
    prs.slide_height = Inches(7.5)
    blank_layout = prs.slide_layouts[6]

    notes_md = ["# RailCore DBMS — Presentation Speaker Notes\n"]

    for idx, sdata in enumerate(SLIDES_DATA, start=1):
        slide = prs.slides.add_slide(blank_layout)
        bg = slide.background
        fill = bg.fill
        fill.solid()
        fill.fore_color.rgb = LIGHT_BG if idx in (1, 10) else WHITE

        # Top accent bar
        bar = slide.shapes.add_shape(1, Inches(0), Inches(0), Inches(13.333), Inches(0.12))
        bar.fill.solid()
        bar.fill.fore_color.rgb = BLUE if idx % 2 else TEAL
        bar.line.fill.background()

        # Slide Number badge
        num_box = slide.shapes.add_textbox(Inches(12.2), Inches(0.25), Inches(0.9), Inches(0.35))
        tf_n = num_box.text_frame
        p_n = tf_n.paragraphs[0]
        p_n.text = f"{idx} / 10"
        p_n.alignment = PP_ALIGN.RIGHT
        p_n.font.size = Pt(11)
        p_n.font.bold = True
        p_n.font.color.rgb = SLATE

        # Title
        title_box = slide.shapes.add_textbox(Inches(0.75), Inches(0.45), Inches(11.3), Inches(0.75))
        tf_t = title_box.text_frame
        tf_t.word_wrap = True
        p_t = tf_t.paragraphs[0]
        p_t.text = sdata["title"]
        p_t.font.size = Pt(28)
        p_t.font.bold = True
        p_t.font.color.rgb = NAVY

        # Subtitle
        sub_box = slide.shapes.add_textbox(Inches(0.75), Inches(1.15), Inches(11.5), Inches(0.45))
        tf_s = sub_box.text_frame
        tf_s.word_wrap = True
        p_s = tf_s.paragraphs[0]
        p_s.text = sdata["subtitle"]
        p_s.font.size = Pt(15)
        p_s.font.color.rgb = TEAL

        has_img = "image" in sdata and os.path.exists(sdata["image"])
        if has_img:
            slide.shapes.add_picture(sdata["image"], Inches(0.75), Inches(1.7), width=Inches(7.6))
            b_left, b_top, b_w, b_h = Inches(8.6), Inches(1.8), Inches(4.1), Inches(4.8)
        else:
            b_left, b_top, b_w, b_h = Inches(0.85), Inches(1.9), Inches(11.6), Inches(4.8)

        body_box = slide.shapes.add_textbox(b_left, b_top, b_w, b_h)
        tf_b = body_box.text_frame
        tf_b.word_wrap = True
        for b_i, bullet in enumerate(sdata["bullets"]):
            p = tf_b.paragraphs[0] if b_i == 0 else tf_b.add_paragraph()
            p.text = f"•  {bullet}"
            p.font.size = Pt(14 if has_img else 17)
            p.font.color.rgb = NAVY
            p.space_after = Pt(14)

        # Speaker notes
        notes_slide = slide.notes_slide
        notes_slide.notes_text_frame.text = sdata["notes"]
        notes_md.append(f"## Slide {idx}: {sdata['title']}\n{sdata['notes']}\n")

    pptx_path = os.path.join(PRES_DIR, "RailCore_DBMS.pptx")
    prs.save(pptx_path)

    notes_path = os.path.join(PRES_DIR, "Speaker_Notes.md")
    with open(notes_path, "w", encoding="utf-8") as fp:
        fp.write("\n".join(notes_md))

    print(f"Generated {pptx_path} and {notes_path}")


if __name__ == "__main__":
    build_pptx()
