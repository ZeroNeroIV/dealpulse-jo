"""
DealPulse JO — FastAPI Backend Server & Flutter Web Static Host.
Zero AI / Zero LLM: 100% deterministic scraping, spec scoring, Temu vetting,
Jordan Feb 2026 landed-cost math, and live configurable auto-refresh scheduler.
"""

from __future__ import annotations

import asyncio
from contextlib import asynccontextmanager
from pathlib import Path
from typing import Any

from fastapi import FastAPI, HTTPException, Query
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import FileResponse
from fastapi.staticfiles import StaticFiles
from pydantic import BaseModel, Field

from .database import (
    VALID_CADENCES,
    add_watchlist_item,
    delete_temu_vetted,
    delete_watchlist_item,
    get_settings,
    get_today_deals,
    init_db,
    list_temu_vetted,
    list_watchlist,
    save_temu_vetted,
    set_setting,
)
from .jordan_scraper import STORES, load_shops_directory, search_jordan_stores
from .scheduler import scheduler
from .temu_engine import (
    build_temu_search_response,
    parse_pasted_temu_text,
    vet_temu_item,
)

PROJECT_ROOT = Path(__file__).resolve().parent.parent.parent
FLUTTER_WEB_BUILD = PROJECT_ROOT / "frontend" / "build" / "web"


@asynccontextmanager
async def lifespan(_: FastAPI):
    init_db()
    scheduler.start()
    yield
    await scheduler.stop()


app = FastAPI(
    title="DealPulse JO — No-AI Jordan Tech & Temu Deals Engine",
    version="1.0.0",
    lifespan=lifespan,
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# --- Pydantic Request Schemas ---

class SchedulerUpdateRequest(BaseModel):
    cadence: str | None = Field(default=None, description="hourly | 6h | daily | weekly | manual")
    auto_refresh_enabled: bool | None = None
    jordan_default: bool | None = None
    temu_default: bool | None = None


class WatchlistCreateRequest(BaseModel):
    query: str = Field(..., min_length=2, max_length=120)
    category: str = "all"
    max_price_jod: float | None = Field(default=None, gt=0)
    jordan_enabled: bool = True
    temu_enabled: bool = True


class TemuVetRequest(BaseModel):
    query_tag: str = ""
    title: str = Field(..., min_length=3)
    shown_price: float = Field(..., gt=0)
    real_sku_price: float | None = Field(default=None, gt=0)
    currency: str = "JOD"
    pack_count: int | None = Field(default=None, ge=1)
    rating: float | None = Field(default=None, ge=0, le=5)
    sold_count: int | None = Field(default=None, ge=0)
    url: str = ""
    duties_bundled: bool = False
    budget_jod: float | None = Field(default=None, gt=0)
    compare_local_jordan: bool = True
    save_to_board: bool = True


class TemuPasteRequest(BaseModel):
    raw_text: str = Field(..., min_length=4)
    query_tag: str = ""
    currency: str = "JOD"
    budget_jod: float | None = Field(default=None, gt=0)
    compare_local_jordan: bool = True
    save_to_board: bool = True


# --- API Endpoints ---

@app.get("/api/health")
async def health() -> dict[str, Any]:
    cfg = get_settings()
    return {
        "status": "ok",
        "engine": "deterministic-no-ai",
        "jordan_stores_count": len(STORES),
        "local_shops_count": len(load_shops_directory()),
        "scheduler_refreshing": scheduler.is_refreshing,
        "scheduler": cfg,
    }


@app.get("/api/search")
async def unified_search(
    q: str = Query(..., min_length=1, description="Product or general category query, e.g. GPU, RTX 4060, Monitor"),
    budget: float | None = Query(default=None, gt=0, description="Optional maximum budget in JOD"),
    min_price: float | None = Query(default=None, ge=0, description="Optional minimum price in JOD"),
    category: str = Query(default="all"),
    condition: str = Query(default="any", pattern="^(any|new|used/refurbished)$"),
    jordan: bool = Query(default=True, description="Switch 1: Enable Jordan Tech Deals live scraper"),
    temu: bool = Query(default=True, description="Switch 2: Enable Temu Deals engine & comparison"),
    obscura_fallback: bool = Query(default=False, description="Use Obscura stealth fallback for failed HTML stores"),
    limit: int = Query(default=35, ge=5, le=100),
) -> dict[str, Any]:
    if not jordan and not temu:
        raise HTTPException(status_code=400, detail="Enable at least one switch (Jordan Tech Deals or Temu Deals).")

    jordan_data: dict[str, Any] | None = None
    temu_data: dict[str, Any] | None = None

    if jordan:
        jordan_data = await search_jordan_stores(
            query=q,
            category=category,
            max_price=budget,
            min_price=min_price,
            condition=condition,
            limit=limit,
            use_obscura_fallback=obscura_fallback,
        )

    if temu:
        local_best_jod: float | None = None
        local_store: str | None = None
        if jordan_data and jordan_data.get("best_overall"):
            local_best_jod = jordan_data["best_overall"].get("price_jod")
            local_store = jordan_data["best_overall"].get("store")
        vetted_rows = list_temu_vetted(query=q, limit=25)
        temu_data = build_temu_search_response(
            query=q,
            vetted_matches=vetted_rows,
            budget_jod=budget,
            local_jordan_best_jod=local_best_jod,
            local_jordan_store=local_store,
        )

    return {
        "query": q.strip(),
        "budget_jod": budget,
        "min_price_jod": min_price,
        "condition": condition,
        "switches": {"jordan": jordan, "temu": temu},
        "jordan": jordan_data,
        "temu": temu_data,
    }


@app.get("/api/deals/today")
async def today_deals(
    category: str = Query(default="all"),
    filter_mode: str = Query(default="all", pattern="^(all|drops|new_today|used)$"),
    max_price: float | None = Query(default=None, gt=0),
    limit: int = Query(default=60, ge=1, le=150),
) -> dict[str, Any]:
    deals = get_today_deals(category=category, filter_mode=filter_mode, max_price=max_price, limit=limit)
    temu_items = list_temu_vetted(limit=20)
    cfg = get_settings()
    return {
        "scheduler": {**cfg, "is_refreshing": scheduler.is_refreshing},
        "total_jordan_deals": len(deals),
        "total_temu_vetted": len(temu_items),
        "deals": deals,
        "temu_vetted": temu_items,
    }


@app.get("/api/scheduler")
async def get_scheduler_status() -> dict[str, Any]:
    cfg = get_settings()
    return {
        **cfg,
        "is_refreshing": scheduler.is_refreshing,
        "available_cadences": list(VALID_CADENCES.keys()),
    }


@app.patch("/api/scheduler")
async def update_scheduler(req: SchedulerUpdateRequest) -> dict[str, Any]:
    if req.cadence is not None:
        if req.cadence not in VALID_CADENCES:
            raise HTTPException(status_code=400, detail=f"Invalid cadence. Choose from {list(VALID_CADENCES.keys())}")
        set_setting("cadence", req.cadence)
    if req.auto_refresh_enabled is not None:
        set_setting("auto_refresh_enabled", "true" if req.auto_refresh_enabled else "false")
    if req.jordan_default is not None:
        set_setting("jordan_default", "true" if req.jordan_default else "false")
    if req.temu_default is not None:
        set_setting("temu_default", "true" if req.temu_default else "false")

    scheduler.notify_settings_changed()
    cfg = get_settings()
    return {
        **cfg,
        "is_refreshing": scheduler.is_refreshing,
        "available_cadences": list(VALID_CADENCES.keys()),
    }


@app.post("/api/refresh")
async def trigger_manual_refresh(wait: bool = Query(default=False)) -> dict[str, Any]:
    if wait:
        return await scheduler.run_sweep_now(reason="manual")
    if scheduler.is_refreshing:
        return {"status": "already_running"}
    asyncio.create_task(scheduler.run_sweep_now(reason="manual"))
    return {"status": "started"}


@app.get("/api/watchlist")
async def get_watchlist() -> dict[str, Any]:
    items = list_watchlist()
    return {"count": len(items), "items": items}


@app.post("/api/watchlist")
async def create_watchlist(req: WatchlistCreateRequest) -> dict[str, Any]:
    item = add_watchlist_item(
        query=req.query,
        category=req.category,
        max_price_jod=req.max_price_jod,
        jordan_enabled=req.jordan_enabled,
        temu_enabled=req.temu_enabled,
    )
    return item


@app.delete("/api/watchlist/{item_id}")
async def remove_watchlist(item_id: int) -> dict[str, Any]:
    ok = delete_watchlist_item(item_id)
    if not ok:
        raise HTTPException(status_code=404, detail="Watchlist item not found")
    return {"deleted": True, "id": item_id}


@app.post("/api/temu/vet")
async def vet_temu_endpoint(req: TemuVetRequest) -> dict[str, Any]:
    local_best_jod: float | None = None
    local_store: str | None = None
    local_comparison: dict[str, Any] | None = None

    if req.compare_local_jordan:
        lookup_query = req.query_tag.strip() or " ".join(req.title.split()[:4])
        if len(lookup_query) >= 2:
            try:
                jres = await search_jordan_stores(query=lookup_query, max_price=req.budget_jod, limit=5)
                if jres.get("best_overall") and jres["best_overall"].get("price_jod"):
                    local_best_jod = jres["best_overall"]["price_jod"]
                    local_store = jres["best_overall"]["store"]
                    local_comparison = jres["best_overall"]
            except Exception:
                pass

    vetted = vet_temu_item(
        title=req.title,
        shown_price=req.shown_price,
        real_sku_price=req.real_sku_price,
        currency=req.currency,
        pack_count=req.pack_count,
        rating=req.rating,
        sold_count=req.sold_count,
        url=req.url,
        duties_bundled=req.duties_bundled,
        budget_jod=req.budget_jod,
        local_jordan_best_jod=local_best_jod,
        local_jordan_store=local_store,
    )

    saved = save_temu_vetted(req.query_tag or req.title[:40], vetted) if req.save_to_board else vetted
    return {"vetted": saved, "local_match": local_comparison}


@app.post("/api/temu/parse-paste")
async def parse_temu_paste_endpoint(req: TemuPasteRequest) -> dict[str, Any]:
    local_best_jod: float | None = None
    local_store: str | None = None

    if req.compare_local_jordan and req.query_tag.strip():
        try:
            jres = await search_jordan_stores(query=req.query_tag.strip(), max_price=req.budget_jod, limit=5)
            if jres.get("best_overall") and jres["best_overall"].get("price_jod"):
                local_best_jod = jres["best_overall"]["price_jod"]
                local_store = jres["best_overall"]["store"]
        except Exception:
            pass

    parsed = parse_pasted_temu_text(
        raw_text=req.raw_text,
        default_currency=req.currency,
        budget_jod=req.budget_jod,
        local_jordan_best_jod=local_best_jod,
        local_jordan_store=local_store,
    )
    saved_items = []
    for item in parsed:
        if req.save_to_board:
            saved_items.append(save_temu_vetted(req.query_tag or item["title"][:40], item))
        else:
            saved_items.append(item)

    return {"count": len(saved_items), "items": saved_items}


@app.get("/api/temu/vetted")
async def get_temu_vetted(q: str | None = None, limit: int = 40) -> dict[str, Any]:
    items = list_temu_vetted(query=q, limit=limit)
    return {"count": len(items), "items": items}


@app.delete("/api/temu/vetted/{item_id}")
async def remove_temu_vetted(item_id: int) -> dict[str, Any]:
    ok = delete_temu_vetted(item_id)
    if not ok:
        raise HTTPException(status_code=404, detail="Vetted item not found")
    return {"deleted": True, "id": item_id}


@app.get("/api/shops")
async def list_shops(
    q: str | None = None,
    area: str | None = None,
    category: str | None = None,
) -> dict[str, Any]:
    shops = load_shops_directory()
    areas = sorted({s["area"] for s in shops if s["area"]})
    categories = sorted({s["category"] for s in shops if s["category"]})

    filtered = shops
    if area and area != "All":
        filtered = [s for s in filtered if area.lower() in s["area"].lower()]
    if category and category != "All":
        filtered = [s for s in filtered if category.lower() in s["category"].lower()]
    if q and q.strip():
        ql = q.strip().lower()
        filtered = [
            s for s in filtered
            if ql in s["shop"].lower()
            or ql in s["what_they_sell"].lower()
            or ql in s["address"].lower()
            or ql in s["area"].lower()
        ]

    return {
        "total": len(filtered),
        "areas": areas,
        "categories": categories,
        "shops": filtered,
    }


@app.get("/api/stores")
async def list_live_stores() -> dict[str, Any]:
    return {
        "count": len(STORES),
        "stores": [
            {
                "id": s.id,
                "name": s.name,
                "base_url": s.base_url,
                "area": s.area,
                "categories": s.categories,
                "mode": s.mode,
            }
            for s in STORES
        ],
    }


# --- Serve compiled Flutter Web app if present ---
if FLUTTER_WEB_BUILD.exists():
    app.mount("/assets", StaticFiles(directory=str(FLUTTER_WEB_BUILD / "assets")), name="flutter_assets")

    @app.get("/{full_path:path}")
    async def serve_flutter_web(full_path: str):
        if full_path.startswith("api/"):
            raise HTTPException(status_code=404, detail="API endpoint not found")
        candidate = FLUTTER_WEB_BUILD / full_path
        if full_path and candidate.is_file():
            return FileResponse(str(candidate))
        index_file = FLUTTER_WEB_BUILD / "index.html"
        if index_file.is_file():
            return FileResponse(str(index_file))
        raise HTTPException(status_code=404, detail="Web bundle not built yet")
