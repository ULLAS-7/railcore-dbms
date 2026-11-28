# RailCore DBMS — Presentation Speaker Notes

## Slide 1: RailCore — Railway Database Management System
Introduce RailCore as an academic relational database prototype inspired by multi-stop railway reservation systems. Emphasize that it uses real SQLite/PostgreSQL relational tables, partial unique indexes, and triggers rather than mocked arrays.

## Slide 2: Problem Statement & Objectives
Explain the 3 core flaws of typical 4-table student projects and how RailCore's 4 objectives solve each directly inside the database layer.

## Slide 3: System Architecture
Walk through the 3-tier flow: Passenger/Admin UI -> FastAPI/Auth API -> Relational Database. Mention how both local Python/SQLite and Vercel WASM execute the exact same schema.sql and triggers.sql.

## Slide 4: Conceptual ER Diagram (Chen Notation)
Point out standard Chen notation: rectangles for entities, diamonds for relationships, ovals for attributes with underlined primary keys, and 1:N / M:N cardinalities.

## Slide 5: Physical Relational Schema Diagram
Highlight the distinction between the conceptual ER diagram (Slide 4) and this physical relational schema showing exact foreign-key arrows and composite keys.

## Slide 6: Normalization & Data Integrity
Use one booking example to show how separating recurring train definitions from dated train_runs and fare_rules eliminates insertion, update, and deletion anomalies.

## Slide 7: SQL Implementation
Show that views, triggers, and constraints execute natively inside the relational database engine and can be inspected live in SQL Studio.

## Slide 8: Advanced Database Engineering
Explain why route-leg uniqueness enforces correctness at the database engine level even under simultaneous concurrent transactions.

## Slide 9: Working Application & Verified Test Results
Share only measured test outcomes from pytest (8 passed in 4.68s) and demonstrate live SQL Studio + Concurrency Experiment in the browser.

## Slide 10: Conclusion & Future Scope
Conclude by summarizing database correctness, startup-ready UX, and potential future applications across multi-stop transportation networks.
