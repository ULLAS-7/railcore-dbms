"""
RailCore 3.0 Unified Server Launcher
Runs the FastAPI + SQLite/PostgreSQL backend and serves the web application on port 8080.
"""
import os
import uvicorn

if __name__ == "__main__":
    port = int(os.environ.get("PORT", "8080"))
    print(f"RailCore 3.0 DBMS Platform running at http://localhost:{port}")
    uvicorn.run("backend.app:app", host="0.0.0.0", port=port, log_level="info")
