"""
Live Auto-Refresh Scheduler for DealPulse JO.
  - Default cadence: hourly (3600s), user-toggleable to hourly / 6h / daily / weekly / manual.
  - Runs sweeps across all tracked watchlist queries so today's deals stay live
    and price changes vs yesterday are recorded in SQLite.
"""

from __future__ import annotations

import asyncio
from datetime import datetime, timedelta, timezone
from typing import Any

from .database import (
    VALID_CADENCES,
    get_settings,
    list_watchlist,
    mark_watchlist_checked,
    set_setting,
    upsert_daily_deals,
    utc_now_iso,
)
from .jordan_scraper import search_jordan_stores


class DealScheduler:
    def __init__(self) -> None:
        self._task: asyncio.Task[None] | None = None
        self._wakeup = asyncio.Event()
        self._lock = asyncio.Lock()
        self._is_running_sweep = False
        self._stopped = False

    @property
    def is_refreshing(self) -> bool:
        return self._is_running_sweep

    def start(self) -> None:
        self._stopped = False
        if self._task is None or self._task.done():
            self._task = asyncio.create_task(self._loop(), name="dealpulse-scheduler")

    async def stop(self) -> None:
        self._stopped = True
        self._wakeup.set()
        if self._task and not self._task.done():
            self._task.cancel()
            try:
                await self._task
            except asyncio.CancelledError:
                pass

    def notify_settings_changed(self) -> None:
        """Recalculate next run immediately when user changes cadence or toggles auto-refresh."""
        self._update_next_run_timestamp()
        self._wakeup.set()

    def _update_next_run_timestamp(self) -> None:
        cfg = get_settings()
        interval = cfg["interval_seconds"]
        if not cfg["auto_refresh_enabled"] or interval <= 0:
            set_setting("next_refresh_at", "")
            return
        last_str = cfg.get("last_refresh_at")
        base = datetime.now(timezone.utc)
        if last_str:
            try:
                base = datetime.fromisoformat(last_str)
            except ValueError:
                base = datetime.now(timezone.utc)
        nxt = base + timedelta(seconds=interval)
        if nxt < datetime.now(timezone.utc):
            nxt = datetime.now(timezone.utc) + timedelta(seconds=5)
        set_setting("next_refresh_at", nxt.isoformat())

    async def run_sweep_now(self, reason: str = "scheduled") -> dict[str, Any]:
        if self._lock.locked():
            return {"status": "already_running"}

        async with self._lock:
            self._is_running_sweep = True
            started_at = utc_now_iso()
            total_updated = 0
            total_new = 0
            total_drops = 0
            queries_run = 0

            try:
                watchlist = list_watchlist()
                for entry in watchlist:
                    if not entry["jordan_enabled"]:
                        continue
                    try:
                        res = await search_jordan_stores(
                            query=entry["query"],
                            category=entry["category"],
                            max_price=entry["max_price_jod"],
                            limit=18,
                        )
                        stats = upsert_daily_deals(
                            watch_query=entry["query"],
                            category=res.get("category") or entry["category"],
                            items=res.get("results", []),
                        )
                        total_updated += stats["updated"]
                        total_new += stats["new_today"]
                        total_drops += stats["price_drops"]
                        mark_watchlist_checked(entry["id"])
                        queries_run += 1
                    except Exception:
                        continue

                finished_at = utc_now_iso()
                summary = (
                    f"{reason.capitalize()} sweep: {total_updated} live deals across {queries_run} trackers "
                    f"({total_drops} price drops, {total_new} new today)"
                )
                set_setting("last_refresh_at", finished_at)
                set_setting("last_refresh_summary", summary)
                self._update_next_run_timestamp()
                return {
                    "status": "completed",
                    "started_at": started_at,
                    "finished_at": finished_at,
                    "queries_run": queries_run,
                    "updated": total_updated,
                    "new_today": total_new,
                    "price_drops": total_drops,
                    "summary": summary,
                }
            finally:
                self._is_running_sweep = False

    async def _loop(self) -> None:
        # Initial startup warm-up if no refresh happened yet or > interval elapsed
        await asyncio.sleep(1.5)
        while not self._stopped:
            cfg = get_settings()
            interval = VALID_CADENCES.get(cfg["cadence"], 3600)
            enabled = cfg["auto_refresh_enabled"] and interval > 0

            if enabled:
                should_run = False
                wait_seconds = float(interval)
                last_str = cfg.get("last_refresh_at")
                if not last_str:
                    should_run = True
                else:
                    try:
                        last_dt = datetime.fromisoformat(last_str)
                        elapsed = (datetime.now(timezone.utc) - last_dt).total_seconds()
                        if elapsed >= interval:
                            should_run = True
                        else:
                            wait_seconds = max(5.0, interval - elapsed)
                    except ValueError:
                        should_run = True

                if should_run:
                    await self.run_sweep_now(reason="scheduled")
                    continue

                self._update_next_run_timestamp()
                self._wakeup.clear()
                try:
                    await asyncio.wait_for(self._wakeup.wait(), timeout=wait_seconds)
                except asyncio.TimeoutError:
                    pass
            else:
                set_setting("next_refresh_at", "")
                self._wakeup.clear()
                await self._wakeup.wait()


scheduler = DealScheduler()
