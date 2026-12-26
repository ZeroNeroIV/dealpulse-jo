"""
SQLite Persistence Layer for DealPulse JO:
  - Scheduler & switch settings (default cadence: hourly)
  - Tracked Watchlist queries (with optional budget & Jordan/Temu switches)
  - Daily Live Deals snapshots + Price History for detecting today's price drops & new specials
  - Vetted Temu Deals library
"""

from __future__ import annotations

import json
import sqlite3
from datetime import datetime, timezone
from pathlib import Path
from typing import Any

DB_PATH = Path(__file__).resolve().parent.parent / "data" / "deals.db"

VALID_CADENCES: dict[str, int] = {
    "hourly": 3600,
    "6h": 21600,
    "daily": 86400,
    "weekly": 604800,
    "manual": 0,
}

DEFAULT_WATCHLIST = [
    {"query": "GPU", "category": "pc", "max_price_jod": 450.0, "jordan_enabled": 1, "temu_enabled": 1},
    {"query": "Gaming Monitor", "category": "monitors", "max_price_jod": 220.0, "jordan_enabled": 1, "temu_enabled": 0},
    {"query": "SSD", "category": "pc", "max_price_jod": 90.0, "jordan_enabled": 1, "temu_enabled": 1},
    {"query": "Gaming Laptop", "category": "laptops", "max_price_jod": 750.0, "jordan_enabled": 1, "temu_enabled": 0},
    {"query": "Mechanical Keyboard", "category": "accessories", "max_price_jod": 65.0, "jordan_enabled": 1, "temu_enabled": 1},
    {"query": "Power Bank", "category": "accessories", "max_price_jod": 40.0, "jordan_enabled": 1, "temu_enabled": 1},
]


def utc_now_iso() -> str:
    return datetime.now(timezone.utc).isoformat()


def today_date_str() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%d")


def get_conn() -> sqlite3.Connection:
    DB_PATH.parent.mkdir(parents=True, exist_ok=True)
    conn = sqlite3.connect(str(DB_PATH), check_same_thread=False)
    conn.row_factory = sqlite3.Row
    return conn


def init_db() -> None:
    conn = get_conn()
    try:
        cur = conn.cursor()
        cur.executescript(
            """
            CREATE TABLE IF NOT EXISTS settings (
                key TEXT PRIMARY KEY,
                value TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS watchlist (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                query TEXT NOT NULL,
                category TEXT NOT NULL DEFAULT 'all',
                max_price_jod REAL,
                jordan_enabled INTEGER NOT NULL DEFAULT 1,
                temu_enabled INTEGER NOT NULL DEFAULT 1,
                created_at TEXT NOT NULL,
                last_checked_at TEXT
            );

            CREATE TABLE IF NOT EXISTS daily_deals (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                deal_key TEXT UNIQUE NOT NULL,
                watch_query TEXT NOT NULL,
                category TEXT NOT NULL,
                source TEXT NOT NULL,
                title TEXT NOT NULL,
                store TEXT NOT NULL,
                store_id TEXT NOT NULL,
                store_area TEXT,
                shop_address TEXT,
                shop_phone TEXT,
                price_jod REAL,
                previous_price_jod REAL,
                price_delta_jod REAL DEFAULT 0,
                condition TEXT NOT NULL DEFAULT 'new',
                in_stock INTEGER NOT NULL DEFAULT 1,
                url TEXT NOT NULL,
                image_url TEXT,
                value_score REAL DEFAULT 0,
                perf_score REAL DEFAULT 0,
                spec_tags_json TEXT DEFAULT '[]',
                spec_summary TEXT DEFAULT '',
                first_seen_date TEXT NOT NULL,
                last_seen_date TEXT NOT NULL,
                updated_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS price_history (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                deal_key TEXT NOT NULL,
                price_jod REAL NOT NULL,
                recorded_date TEXT NOT NULL,
                recorded_at TEXT NOT NULL
            );

            CREATE TABLE IF NOT EXISTS temu_vetted (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                query_tag TEXT NOT NULL DEFAULT '',
                title TEXT NOT NULL,
                url TEXT NOT NULL DEFAULT '',
                grid_price_jod REAL NOT NULL,
                real_sku_price_jod REAL NOT NULL,
                pack_count INTEGER NOT NULL DEFAULT 1,
                unit_price_jod REAL NOT NULL,
                rating REAL,
                sold_count INTEGER,
                duties_bundled INTEGER NOT NULL DEFAULT 0,
                estimated_landed_jod REAL NOT NULL,
                verdict TEXT NOT NULL,
                verdict_reason TEXT NOT NULL,
                risk_flags_json TEXT DEFAULT '[]',
                spec_tags_json TEXT DEFAULT '[]',
                value_score REAL DEFAULT 0,
                local_jordan_best_jod REAL,
                local_jordan_store TEXT,
                created_at TEXT NOT NULL
            );

            CREATE INDEX IF NOT EXISTS idx_price_history_key ON price_history(deal_key, recorded_date);
            CREATE INDEX IF NOT EXISTS idx_daily_deals_date ON daily_deals(last_seen_date, value_score DESC);
            """
        )

        # Default settings: Hourly updates enabled by default per user request!
        defaults = {
            "cadence": "hourly",
            "auto_refresh_enabled": "true",
            "jordan_default": "true",
            "temu_default": "true",
            "last_refresh_at": "",
            "next_refresh_at": "",
            "last_refresh_summary": "Initializing live sweep...",
        }
        for k, v in defaults.items():
            cur.execute("INSERT OR IGNORE INTO settings(key, value) VALUES (?, ?)", (k, v))

        # Seed default watchlist only on first init
        count = cur.execute("SELECT COUNT(*) FROM watchlist").fetchone()[0]
        if count == 0:
            now = utc_now_iso()
            for w in DEFAULT_WATCHLIST:
                cur.execute(
                    """
                    INSERT INTO watchlist(query, category, max_price_jod, jordan_enabled, temu_enabled, created_at)
                    VALUES (?, ?, ?, ?, ?, ?)
                    """,
                    (w["query"], w["category"], w["max_price_jod"], w["jordan_enabled"], w["temu_enabled"], now),
                )
        conn.commit()
    finally:
        conn.close()


def get_settings() -> dict[str, Any]:
    conn = get_conn()
    try:
        rows = conn.execute("SELECT key, value FROM settings").fetchall()
        raw = {r["key"]: r["value"] for r in rows}
        cadence = raw.get("cadence", "hourly")
        if cadence not in VALID_CADENCES:
            cadence = "hourly"
        return {
            "cadence": cadence,
            "interval_seconds": VALID_CADENCES[cadence],
            "auto_refresh_enabled": raw.get("auto_refresh_enabled", "true") == "true",
            "jordan_default": raw.get("jordan_default", "true") == "true",
            "temu_default": raw.get("temu_default", "true") == "true",
            "last_refresh_at": raw.get("last_refresh_at") or None,
            "next_refresh_at": raw.get("next_refresh_at") or None,
            "last_refresh_summary": raw.get("last_refresh_summary", ""),
        }
    finally:
        conn.close()


def set_setting(key: str, value: str) -> None:
    conn = get_conn()
    try:
        conn.execute(
            "INSERT INTO settings(key, value) VALUES (?, ?) ON CONFLICT(key) DO UPDATE SET value=excluded.value",
            (key, value),
        )
        conn.commit()
    finally:
        conn.close()


def list_watchlist() -> list[dict[str, Any]]:
    conn = get_conn()
    try:
        rows = conn.execute("SELECT * FROM watchlist ORDER BY id ASC").fetchall()
        return [
            {
                "id": r["id"],
                "query": r["query"],
                "category": r["category"],
                "max_price_jod": r["max_price_jod"],
                "jordan_enabled": bool(r["jordan_enabled"]),
                "temu_enabled": bool(r["temu_enabled"]),
                "created_at": r["created_at"],
                "last_checked_at": r["last_checked_at"],
            }
            for r in rows
        ]
    finally:
        conn.close()


def add_watchlist_item(
    query: str,
    category: str = "all",
    max_price_jod: float | None = None,
    jordan_enabled: bool = True,
    temu_enabled: bool = True,
) -> dict[str, Any]:
    conn = get_conn()
    try:
        now = utc_now_iso()
        cur = conn.execute(
            """
            INSERT INTO watchlist(query, category, max_price_jod, jordan_enabled, temu_enabled, created_at)
            VALUES (?, ?, ?, ?, ?, ?)
            """,
            (query.strip(), category, max_price_jod, int(jordan_enabled), int(temu_enabled), now),
        )
        conn.commit()
        new_id = cur.lastrowid
        return {
            "id": new_id,
            "query": query.strip(),
            "category": category,
            "max_price_jod": max_price_jod,
            "jordan_enabled": jordan_enabled,
            "temu_enabled": temu_enabled,
            "created_at": now,
            "last_checked_at": None,
        }
    finally:
        conn.close()


def delete_watchlist_item(item_id: int) -> bool:
    conn = get_conn()
    try:
        cur = conn.execute("DELETE FROM watchlist WHERE id = ?", (item_id,))
        conn.commit()
        return cur.rowcount > 0
    finally:
        conn.close()


def mark_watchlist_checked(item_id: int) -> None:
    conn = get_conn()
    try:
        conn.execute("UPDATE watchlist SET last_checked_at = ? WHERE id = ?", (utc_now_iso(), item_id))
        conn.commit()
    finally:
        conn.close()


def upsert_daily_deals(watch_query: str, category: str, items: list[dict[str, Any]]) -> dict[str, int]:
    """
    Stores refreshed deals and computes live price deltas vs prior snapshots
    so today's deals highlight price drops and newly discovered items.
    """
    conn = get_conn()
    today = today_date_str()
    now = utc_now_iso()
    new_count = 0
    drop_count = 0
    updated_count = 0

    try:
        for item in items:
            price = item.get("price_jod")
            if price is None:
                continue
            deal_key = f"{item.get('source', 'jordan')}|{item.get('store_id', '')}|{item.get('url', '')}"
            existing = conn.execute(
                "SELECT price_jod, previous_price_jod, first_seen_date FROM daily_deals WHERE deal_key = ?",
                (deal_key,),
            ).fetchone()

            if existing:
                old_price = existing["price_jod"]
                first_seen = existing["first_seen_date"]
                if old_price is not None and abs(price - old_price) >= 0.01:
                    prev_price = old_price
                    delta = round(price - old_price, 2)
                    if delta < 0:
                        drop_count += 1
                else:
                    prev_price = existing["previous_price_jod"]
                    delta = round(price - prev_price, 2) if prev_price is not None else 0.0
            else:
                prev_price = None
                delta = 0.0
                first_seen = today
                new_count += 1

            conn.execute(
                """
                INSERT INTO daily_deals (
                    deal_key, watch_query, category, source, title, store, store_id,
                    store_area, shop_address, shop_phone, price_jod, previous_price_jod,
                    price_delta_jod, condition, in_stock, url, image_url, value_score,
                    perf_score, spec_tags_json, spec_summary, first_seen_date,
                    last_seen_date, updated_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(deal_key) DO UPDATE SET
                    watch_query=excluded.watch_query,
                    category=excluded.category,
                    title=excluded.title,
                    price_jod=excluded.price_jod,
                    previous_price_jod=excluded.previous_price_jod,
                    price_delta_jod=excluded.price_delta_jod,
                    condition=excluded.condition,
                    in_stock=excluded.in_stock,
                    image_url=excluded.image_url,
                    value_score=excluded.value_score,
                    perf_score=excluded.perf_score,
                    spec_tags_json=excluded.spec_tags_json,
                    spec_summary=excluded.spec_summary,
                    last_seen_date=excluded.last_seen_date,
                    updated_at=excluded.updated_at
                """,
                (
                    deal_key,
                    watch_query,
                    category,
                    item.get("source", "jordan"),
                    item.get("title", ""),
                    item.get("store", ""),
                    item.get("store_id", ""),
                    item.get("store_area", ""),
                    item.get("shop_address", ""),
                    item.get("shop_phone", ""),
                    price,
                    prev_price,
                    delta,
                    item.get("condition", "new"),
                    int(bool(item.get("in_stock", True))),
                    item.get("url", ""),
                    item.get("image_url"),
                    float(item.get("value_score", 0.0)),
                    float(item.get("perf_score", 0.0)),
                    json.dumps(item.get("spec_tags", []), ensure_ascii=False),
                    item.get("spec_summary", ""),
                    first_seen,
                    today,
                    now,
                ),
            )

            # Record one price history point per day per item (or if price changed today)
            last_hist = conn.execute(
                "SELECT price_jod, recorded_date FROM price_history WHERE deal_key = ? ORDER BY id DESC LIMIT 1",
                (deal_key,),
            ).fetchone()
            if not last_hist or last_hist["recorded_date"] != today or abs(last_hist["price_jod"] - price) >= 0.01:
                conn.execute(
                    "INSERT INTO price_history(deal_key, price_jod, recorded_date, recorded_at) VALUES (?, ?, ?, ?)",
                    (deal_key, price, today, now),
                )
            updated_count += 1

        conn.commit()
        return {"updated": updated_count, "new_today": new_count, "price_drops": drop_count}
    finally:
        conn.close()


def get_today_deals(
    category: str | None = None,
    filter_mode: str = "all",
    max_price: float | None = None,
    limit: int = 60,
) -> list[dict[str, Any]]:
    conn = get_conn()
    today = today_date_str()
    try:
        clauses = ["in_stock = 1"]
        params: list[Any] = []

        if category and category != "all":
            clauses.append("(category = ? OR LOWER(watch_query) = LOWER(?))")
            params.extend([category, category])
        if filter_mode == "drops":
            clauses.append("price_delta_jod < 0")
        elif filter_mode == "new_today":
            clauses.append("first_seen_date = ?")
            params.append(today)
        elif filter_mode == "used":
            clauses.append("condition != 'new'")

        if max_price is not None:
            clauses.append("price_jod <= ?")
            params.append(max_price)

        where_sql = " AND ".join(clauses)
        rows = conn.execute(
            f"""
            SELECT * FROM daily_deals
            WHERE {where_sql}
            ORDER BY
                CASE WHEN price_delta_jod < 0 THEN 0 ELSE 1 END,
                CASE WHEN last_seen_date = ? THEN 0 ELSE 1 END,
                value_score DESC,
                price_jod ASC
            LIMIT ?
            """,
            [*params, today, limit],
        ).fetchall()

        results: list[dict[str, Any]] = []
        for r in rows:
            is_new_today = r["first_seen_date"] == today
            delta = float(r["price_delta_jod"] or 0.0)
            badge = None
            if delta < 0:
                badge = f"Dropped {abs(delta):.0f} JOD"
            elif is_new_today:
                badge = "New Today"
            elif float(r["value_score"] or 0) >= 75:
                badge = "Top Value"

            results.append({
                "deal_key": r["deal_key"],
                "watch_query": r["watch_query"],
                "category": r["category"],
                "source": r["source"],
                "title": r["title"],
                "store": r["store"],
                "store_id": r["store_id"],
                "store_area": r["store_area"],
                "shop_address": r["shop_address"],
                "shop_phone": r["shop_phone"],
                "price_jod": r["price_jod"],
                "previous_price_jod": r["previous_price_jod"],
                "price_delta_jod": delta,
                "condition": r["condition"],
                "in_stock": bool(r["in_stock"]),
                "url": r["url"],
                "image_url": r["image_url"],
                "value_score": r["value_score"],
                "perf_score": r["perf_score"],
                "spec_tags": json.loads(r["spec_tags_json"] or "[]"),
                "spec_summary": r["spec_summary"],
                "first_seen_date": r["first_seen_date"],
                "last_seen_date": r["last_seen_date"],
                "updated_at": r["updated_at"],
                "is_new_today": is_new_today,
                "is_price_drop": delta < 0,
                "deal_badge": badge,
            })
        return results
    finally:
        conn.close()


def save_temu_vetted(query_tag: str, vetted: dict[str, Any]) -> dict[str, Any]:
    conn = get_conn()
    now = utc_now_iso()
    try:
        cur = conn.execute(
            """
            INSERT INTO temu_vetted (
                query_tag, title, url, grid_price_jod, real_sku_price_jod,
                pack_count, unit_price_jod, rating, sold_count, duties_bundled,
                estimated_landed_jod, verdict, verdict_reason, risk_flags_json,
                spec_tags_json, value_score, local_jordan_best_jod,
                local_jordan_store, created_at
            ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
            """,
            (
                query_tag.strip(),
                vetted["title"],
                vetted.get("url", ""),
                vetted["grid_price_jod"],
                vetted["real_sku_price_jod"],
                vetted["pack_count"],
                vetted["unit_price_jod"],
                vetted.get("rating"),
                vetted.get("sold_count"),
                int(bool(vetted["landed_cost"]["duties_bundled"])),
                vetted["landed_cost"]["estimated_landed_jod"],
                vetted["verdict"],
                vetted["verdict_reason"],
                json.dumps(vetted.get("risk_flags", []), ensure_ascii=False),
                json.dumps(vetted.get("spec_tags", []), ensure_ascii=False),
                float(vetted.get("value_score", 0.0)),
                vetted.get("local_jordan_best_jod"),
                vetted.get("local_jordan_store"),
                now,
            ),
        )
        conn.commit()
        return {**vetted, "id": cur.lastrowid, "query_tag": query_tag.strip(), "created_at": now}
    finally:
        conn.close()


def list_temu_vetted(query: str | None = None, limit: int = 40) -> list[dict[str, Any]]:
    conn = get_conn()
    try:
        if query and query.strip():
            tokens = [t.lower() for t in query.strip().split() if len(t) > 1]
            rows = conn.execute("SELECT * FROM temu_vetted ORDER BY id DESC LIMIT 200").fetchall()
            matched = []
            for r in rows:
                hay = f"{r['query_tag']} {r['title']}".lower()
                if any(tok in hay for tok in tokens):
                    matched.append(r)
            rows = matched[:limit]
        else:
            rows = conn.execute("SELECT * FROM temu_vetted ORDER BY id DESC LIMIT ?", (limit,)).fetchall()

        return [
            {
                "id": r["id"],
                "query_tag": r["query_tag"],
                "title": r["title"],
                "url": r["url"],
                "grid_price_jod": r["grid_price_jod"],
                "real_sku_price_jod": r["real_sku_price_jod"],
                "pack_count": r["pack_count"],
                "unit_price_jod": r["unit_price_jod"],
                "rating": r["rating"],
                "sold_count": r["sold_count"],
                "duties_bundled": bool(r["duties_bundled"]),
                "estimated_landed_jod": r["estimated_landed_jod"],
                "verdict": r["verdict"],
                "verdict_reason": r["verdict_reason"],
                "risk_flags": json.loads(r["risk_flags_json"] or "[]"),
                "spec_tags": json.loads(r["spec_tags_json"] or "[]"),
                "value_score": r["value_score"],
                "local_jordan_best_jod": r["local_jordan_best_jod"],
                "local_jordan_store": r["local_jordan_store"],
                "created_at": r["created_at"],
            }
            for r in rows
        ]
    finally:
        conn.close()


def delete_temu_vetted(item_id: int) -> bool:
    conn = get_conn()
    try:
        cur = conn.execute("DELETE FROM temu_vetted WHERE id = ?", (item_id,))
        conn.commit()
        return cur.rowcount > 0
    finally:
        conn.close()
