# RailCore 3.0 — Entity-Relationship & Schema Mapping (`ER_Diagram.md`)

This document aligns the **Conceptual Chen ER Diagram** ([`diagrams/ER_Diagram.svg`](diagrams/ER_Diagram.svg)) with the **13 Physical Tables** in [`database/schema.sql`](database/schema.sql) and [`diagrams/Relational_Schema.svg`](diagrams/Relational_Schema.svg).

## Conceptual ER vs. Physical Tables Mapping
- **10 Core Entities in Chen ER Diagram:** `USERS`, `BOOKINGS`, `BOOKING_PASSENGERS`, `SEAT_ALLOCATIONS`, `PAYMENTS`, `TRAIN_RUNS`, `TRAINS`, `STATIONS`, `COACHES`, `BERTHS`.
- **How the remaining 3 physical tables map cleanly:**
  1. `train_route_stops` $\leftarrow$ Materialization of the **M:N `STOPS_AT`** relationship between `STATIONS` and `TRAINS`.
  2. `fare_rules` $\leftarrow$ Pricing policy lookup table (by `train_type`, `class_code`), shown in `Relational_Schema.svg`.
  3. `promotion_audit_logs` $\leftarrow$ System audit log populated by cancellation/promotion triggers, shown in `Relational_Schema.svg`.

## Complete 13-Table Crow's Foot ER Diagram (Mermaid.js)

```mermaid
erDiagram
    USERS ||--o{ BOOKINGS : "makes"
    STATIONS ||--o{ TRAIN_ROUTE_STOPS : "has stops at"
    STATIONS ||--o{ BOOKINGS : "boarding / destination"
    TRAINS ||--o{ TRAIN_ROUTE_STOPS : "follows route"
    TRAINS ||--o{ TRAIN_RUNS : "operates on date"
    TRAINS ||--o{ COACHES : "marshals"
    COACHES ||--o{ BERTHS : "contains"
    TRAIN_RUNS ||--o{ BOOKINGS : "reserved on"
    TRAIN_RUNS ||--o{ SEAT_ALLOCATIONS : "tracks legs"
    TRAIN_RUNS ||--o{ PROMOTION_AUDIT_LOGS : "audits"
    BOOKINGS ||--|{ BOOKING_PASSENGERS : "contains"
    BOOKINGS ||--|| PAYMENTS : "settled by"
    BOOKING_PASSENGERS ||--o{ SEAT_ALLOCATIONS : "occupies legs"
    BERTHS ||--o{ SEAT_ALLOCATIONS : "locked by"
    FARE_RULES ||--o{ TRAINS : "prices"
```
