"""
RailCore 3.0 Automated Verification Suite (pytest)
Covers: Segment Locking, Concurrency Conflicts, Idempotency, Cancellation Triggers,
Transaction Rollback, Persistence, Security RBAC, and Sandbox Isolation.
"""
import os
import tempfile
import pytest
from fastapi.testclient import TestClient


@pytest.fixture()
def client(tmp_path, monkeypatch):
    db_file = str(tmp_path / "test_railcore.db")
    sb_file = str(tmp_path / "test_sandbox.db")
    monkeypatch.setenv("RAILCORE_DB_PATH", db_file)
    monkeypatch.setenv("RAILCORE_SANDBOX_PATH", sb_file)

    import backend.app as app_mod
    monkeypatch.setattr(app_mod, "DB_PATH", db_file)
    monkeypatch.setattr(app_mod, "SANDBOX_DB_PATH", sb_file)
    app_mod._SESSION_CONNS.clear()

    from init_db import init_database
    init_database(db_file).close()

    with TestClient(app_mod.app) as c:
        yield c

    for conn in list(app_mod._SESSION_CONNS.values()):
        try:
            conn.close()
        except Exception:
            pass
    app_mod._SESSION_CONNS.clear()


def _login(client, email, password):
    r = client.post("/api/auth/login", json={"email": email, "password": password})
    assert r.status_code == 200, r.text
    return r.json()["token"]


def test_non_overlapping_segment_reuse_and_persistence(client):
    # Seed already proves Seat 12 shared; now book two non-overlapping segments on Run 1 Class EC
    tok = _login(client, "passenger@railcore.in", "RailCore@123")
    headers = {"Authorization": f"Bearer {tok}"}

    r1 = client.post("/api/bookings", headers=headers, json={
        "run_id": 1, "from_station": "MYS", "to_station": "SBC",
        "class_code": "EC", "quota_type": "GN", "idempotency_key": "t-seg-1",
        "passengers": [{"name": "Test Pax A", "age": 30, "gender": "Male", "berth_preference": "WS"}]
    })
    assert r1.status_code == 200
    pnr1 = r1.json()["pnr_number"]

    r2 = client.post("/api/bookings", headers=headers, json={
        "run_id": 1, "from_station": "SBC", "to_station": "MAS",
        "class_code": "EC", "quota_type": "GN", "idempotency_key": "t-seg-2",
        "passengers": [{"name": "Test Pax B", "age": 28, "gender": "Female", "berth_preference": "WS"}]
    })
    assert r2.status_code == 200
    pnr2 = r2.json()["pnr_number"]

    # Both should be CNF and persist in PNR lookup
    p1 = client.get(f"/api/pnr/{pnr1}", headers=headers).json()["records"][0]
    p2 = client.get(f"/api/pnr/{pnr2}", headers=headers).json()["records"][0]
    assert p1["current_status"] == "CNF"
    assert p2["current_status"] == "CNF"
    assert p1["berth_number"] == p2["berth_number"]  # Reused same physical berth!


def test_simultaneous_overlapping_concurrency_conflict(client):
    res = client.post("/api/concurrency/run", json={
        "run_id": 1, "berth_id": 3,
        "tx_a_from_seq": 1, "tx_a_to_seq": 3,
        "tx_b_from_seq": 2, "tx_b_to_seq": 4
    })
    assert res.status_code == 200
    data = res.json()
    statuses = {data["transaction_a"]["status"], data["transaction_b"]["status"]}
    assert "COMMITTED" in statuses
    assert "CONFLICT_ROLLED_BACK" in statuses
    assert len(data["final_persisted_rows"]) == 2  # Only winning tx legs persisted


def test_idempotency_prevents_duplicate_booking(client):
    tok = _login(client, "passenger@railcore.in", "RailCore@123")
    headers = {"Authorization": f"Bearer {tok}"}
    payload = {
        "run_id": 1, "from_station": "MYS", "to_station": "SBC",
        "class_code": "CC", "quota_type": "GN", "idempotency_key": "idem-dup-99",
        "passengers": [{"name": "Dup Test", "age": 40, "gender": "Male", "berth_preference": "None"}]
    }
    first = client.post("/api/bookings", headers=headers, json=payload).json()
    second = client.post("/api/bookings", headers=headers, json=payload).json()
    assert first["pnr_number"] == second["pnr_number"]
    assert second.get("idempotent_replay") is True


def test_invalid_route_and_invalid_date(client):
    tok = _login(client, "passenger@railcore.in", "RailCore@123")
    headers = {"Authorization": f"Bearer {tok}"}

    bad_route = client.post("/api/bookings", headers=headers, json={
        "run_id": 1, "from_station": "MAS", "to_station": "MYS",  # Reverse of 20608!
        "class_code": "CC", "quota_type": "GN",
        "passengers": [{"name": "Bad Route", "age": 25, "gender": "Male"}]
    })
    assert bad_route.status_code == 400

    bad_date = client.get("/api/trains/search?from_station=MYS&to_station=MAS&journey_date=not-a-date")
    assert bad_date.status_code == 400


def test_multi_passenger_and_senior_lb_priority(client):
    tok = _login(client, "passenger@railcore.in", "RailCore@123")
    headers = {"Authorization": f"Bearer {tok}"}
    r = client.post("/api/bookings", headers=headers, json={
        "run_id": 1, "from_station": "MYS", "to_station": "SBC",
        "class_code": "CC", "quota_type": "GN", "idempotency_key": "multi-pax-1",
        "passengers": [
            {"name": "Senior Citizen", "age": 68, "gender": "Male", "berth_preference": "WS"},
            {"name": "Young Companion", "age": 25, "gender": "Male", "berth_preference": "None"}
        ]
    })
    assert r.status_code == 200
    pnr = r.json()["pnr_number"]
    recs = client.get(f"/api/pnr/{pnr}", headers=headers).json()["records"]
    assert len(recs) == 2
    assert recs[0]["berth_type"] == "LB"


def test_waitlist_promotion_trigger_and_repeated_cancel(client):
    tok = _login(client, "teacher@railcore.in", "AdminDBMS@2026")
    headers = {"Authorization": f"Bearer {tok}"}

    # Cancel Arun Kumar (PNR 2345678905) -> should promote Sneha (2345678903) RAC->CNF & Karthik (2345678904) WL->RAC
    c1 = client.post("/api/bookings/2345678905/cancel", headers=headers)
    assert c1.status_code == 200, c1.text
    events = c1.json()["audit_events"]
    assert len(events) >= 2

    sneha = client.get("/api/pnr/2345678903", headers=headers).json()["records"][0]
    karthik = client.get("/api/pnr/2345678904", headers=headers).json()["records"][0]
    assert sneha["current_status"] == "CNF"
    assert karthik["current_status"] == "RAC"

    # Repeated cancellation must return 409 Conflict
    c2 = client.post("/api/bookings/2345678905/cancel", headers=headers)
    assert c2.status_code == 409


def test_sql_studio_security_rollback_and_sandbox_isolation(client):
    # 1. Public Read-Only rejects INSERT
    pub = client.post("/api/sql/execute", json={
        "query": "INSERT INTO stations VALUES ('TST','Test','SR','C','S',2,10,80);",
        "workspace": "PUBLIC_READONLY"
    })
    assert pub.status_code == 403

    # 2. Unauthenticated Teacher Demo mutation rejected
    unauth = client.post("/api/sql/execute", json={
        "query": "DELETE FROM stations WHERE station_code = 'HWH';",
        "workspace": "TEACHER_DEMO"
    })
    assert unauth.status_code == 403

    # 3. Authenticated Teacher Demo supports BEGIN + DELETE + ROLLBACK
    tok = _login(client, "teacher@railcore.in", "AdminDBMS@2026")
    headers = {"Authorization": f"Bearer {tok}"}
    assert client.post("/api/sql/execute", headers=headers, json={"query": "BEGIN;", "workspace": "TEACHER_DEMO", "session_id": "t1"}).status_code == 200
    assert client.post("/api/sql/execute", headers=headers, json={"query": "DELETE FROM stations WHERE station_code = 'HWH';", "workspace": "TEACHER_DEMO", "session_id": "t1"}).status_code == 200
    assert client.post("/api/sql/execute", headers=headers, json={"query": "ROLLBACK;", "workspace": "TEACHER_DEMO", "session_id": "t1"}).status_code == 200
    chk = client.post("/api/sql/execute", json={"query": "SELECT * FROM stations WHERE station_code = 'HWH';", "workspace": "PUBLIC_READONLY"}).json()
    assert chk["row_count"] == 1

    # 4. Sandbox DDL does not affect main DB
    sb = client.post("/api/sql/execute", json={"query": "CREATE TABLE sb_only_tbl (id INT);", "workspace": "SANDBOX", "session_id": "s1"})
    assert sb.status_code == 200
    main_chk = client.post("/api/sql/execute", json={"query": "SELECT name FROM sqlite_master WHERE name = 'sb_only_tbl';", "workspace": "PUBLIC_READONLY"}).json()
    assert main_chk["row_count"] == 0


def test_public_pnr_redacts_sensitive_fields(client):
    r = client.get("/api/pnr/2345678901")
    assert r.status_code == 200
    data = r.json()
    assert data["authorized"] is False
    assert data["records"][0]["passenger_name"].endswith("***")
    assert data["records"][0]["age"] is None


def test_admin_crud_trains_runs_and_fare_rules(client):
    tok = _login(client, "teacher@railcore.in", "AdminDBMS@2026")
    headers = {"Authorization": f"Bearer {tok}"}

    # 1. Deleting referenced train 20608 must be blocked (409)
    del_ref = client.delete("/api/admin/trains/20608", headers=headers)
    assert del_ref.status_code == 409

    # 2. Add and delete an unreferenced train
    add_tr = client.post("/api/admin/trains", headers=headers, json={
        "train_number": 12999, "train_name": "Test Express", "train_type": "Express", "base_speed_kmph": 70.0
    })
    assert add_tr.status_code == 200
    assert client.delete("/api/admin/trains/12999", headers=headers).status_code == 200

    # 3. Update fare rule and verify persisted
    upd_fr = client.put("/api/admin/fare-rules/1", headers=headers, json={"base_rate_paise_per_km": 200, "tatkal_surcharge_pct": 25})
    assert upd_fr.status_code == 200
    rules = client.get("/api/admin/fare-rules").json()
    assert rules[0]["base_rate_paise_per_km"] == 200

