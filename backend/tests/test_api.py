"""API integration tests for DealPulse JO FastAPI endpoints (scheduler, watchlist, Temu vet, shops)."""

from __future__ import annotations

from fastapi.testclient import TestClient

from app.database import init_db
from app.main import app


def test_api_endpoints():
    init_db()
    client = TestClient(app)

    # 1. Health check
    r = client.get("/api/health")
    assert r.status_code == 200
    data = r.json()
    assert data["engine"] == "deterministic-no-ai"
    assert data["jordan_stores_count"] == 25
    assert data["local_shops_count"] >= 145

    # 2. Scheduler default is hourly, and can toggle daily/weekly/6h/hourly
    r = client.get("/api/scheduler")
    assert r.status_code == 200
    assert r.json()["cadence"] == "hourly"

    for cad in ["daily", "weekly", "6h", "hourly"]:
        u = client.patch("/api/scheduler", json={"cadence": cad})
        assert u.status_code == 200
        assert u.json()["cadence"] == cad

    # 3. Shops directory search
    r = client.get("/api/shops", params={"area": "Gardens"})
    assert r.status_code == 200
    assert r.json()["total"] >= 20

    # 4. Temu single vet & cleanup
    r = client.post(
        "/api/temu/vet",
        json={
            "query_tag": "cable",
            "title": "UGREEN 100W USB-C Cable 2-Pack",
            "shown_price": 5.5,
            "real_sku_price": 6.0,
            "currency": "JOD",
            "rating": 4.8,
            "sold_count": 2500,
            "compare_local_jordan": False,
            "save_to_board": True,
        },
    )
    assert r.status_code == 200
    vetted = r.json()["vetted"]
    assert vetted["pack_count"] == 2
    assert vetted["unit_price_jod"] == 3.0
    assert vetted["landed_cost"]["estimated_landed_jod"] == 11.0  # 6 + 5 min parcel fee
    vid = vetted["id"]
    d = client.delete(f"/api/temu/vetted/{vid}")
    assert d.status_code == 200

    # 5. Watchlist create & delete
    w = client.post("/api/watchlist", json={"query": "RTX 5070", "max_price_jod": 600})
    assert w.status_code == 200
    wid = w.json()["id"]
    wd = client.delete(f"/api/watchlist/{wid}")
    assert wd.status_code == 200

    print("ALL_API_TESTS_PASSED")


if __name__ == "__main__":
    test_api_endpoints()
