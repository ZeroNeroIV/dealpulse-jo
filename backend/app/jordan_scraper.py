"""
Jordan Tech Deals — Live 25-Store Deterministic Scraper & 149-Shop Directory.
Ported & enhanced from the jordan-tech-deals skill:
  - 19 OpenCart / WooCommerce HTML stores (async HTTPX + BeautifulSoup4)
  - 6 Shopify Predictive Search JSON stores
  - Optional Obscura CLI stealth JS fallback for stores needing JS rendering
  - Bundled 149 Amman & Irbid physical shop directory (amman_irbid_shops.csv)
"""

from __future__ import annotations

import asyncio
import csv
import os
import re
import shutil
import subprocess
from dataclasses import asdict, dataclass
from pathlib import Path
from typing import Any
from urllib.parse import quote_plus, urljoin, urlparse

import httpx
from bs4 import BeautifulSoup

from .spec_engine import (
    ACCESSORY_KEYWORDS,
    build_query_plan,
    score_and_rank_results,
)

DATA_DIR = Path(__file__).resolve().parent.parent / "data"
SHOPS_CSV = DATA_DIR / "amman_irbid_shops.csv"
OBSCURA_BIN = Path(r"C:\Users\alame\.local\obscura\obscura.exe")

HEADERS = {
    "User-Agent": (
        "Mozilla/5.0 (Windows NT 10.0; Win64; x64) "
        "AppleWebKit/537.36 (KHTML, like Gecko) "
        "Chrome/131.0.0.0 Safari/537.36"
    ),
    "Accept-Language": "en-US,en;q=0.9,ar;q=0.8",
}

USED_KEYWORDS = {
    "used", "pre-owned", "preowned", "refurbished", "renewed", "open box",
    "open-box", "second hand", "second-hand", "مستعمل", "مجدد", "بحالة ممتازة",
}


@dataclass
class StoreConfig:
    id: str
    name: str
    base_url: str
    search_url: str
    area: str
    categories: list[str]
    card_selectors: list[str]
    title_selectors: list[str]
    price_selectors: list[str]
    link_selectors: list[str]
    mode: str = "html"
    decimal_comma_3: bool = False


STORES: list[StoreConfig] = [
    # --- OpenCart Stores ---
    StoreConfig("citycenter", "City Center", "https://citycenter.jo",
                "https://citycenter.jo/index.php?route=product/search&search={query}", "Gardens",
                ["pc", "laptops", "gaming", "accessories", "monitors"],
                [".product-layout", ".product-thumb"], [".name a", "h4 a", "h3 a", ".name", "h4"],
                [".price-new", ".price"], [".name a", "h4 a", ".image a", "a[href]"]),
    StoreConfig("gts", "GTS Jordan", "https://gts.jo",
                "https://gts.jo/index.php?route=product/search&search={query}", "Amman / Online",
                ["pc", "laptops", "gaming", "monitors", "mobiles", "accessories"],
                [".product-thumb", ".product-layout"], [".name a", "h4 a", ".caption a", "h4", ".name"],
                [".price-new", ".price"], [".name a", "h4 a", "a[href]"]),
    StoreConfig("os_jo", "Oriental Store", "https://os-jo.com",
                "https://os-jo.com/index.php?route=product/search&search={query}", "Gardens",
                ["pc", "gaming", "laptops", "accessories"],
                [".card", ".product-layout", ".product-thumb"],
                [".card-title a", "h5 a", "h4 a", ".name a", "h5", "h4", ".card-title"],
                [".price-new", ".price", ".card-text"], [".card-title a", "h5 a", "h4 a", "a[href]"]),
    StoreConfig("taipei", "Taipei Computer", "https://taipeicomputer.jo",
                "https://taipeicomputer.jo/index.php?route=product/search&search={query}", "Gardens",
                ["pc", "gaming", "monitors", "accessories"],
                [".product", ".product-layout", ".product-thumb"], [".name a", "h4 a", "h3 a", ".name"],
                [".price-new", ".price"], [".name a", "h4 a", "a[href]"]),
    StoreConfig("compujordan", "Compu Jordan", "https://compujordan.com",
                "https://compujordan.com/index.php?route=product/search&search={query}", "Gardens",
                ["pc", "laptops", "gaming", "monitors", "accessories"],
                [".product-thumb", ".product-layout"], ["h4 a", ".name a", "h3 a", "h4", ".name"],
                [".price-new", ".price"], ["h4 a", ".name a", "a[href]"]),
    StoreConfig("gds", "Green Dara Stars (GDS)", "https://gds.jo",
                "https://gds.jo/index.php?route=product/search&search={query}", "Gardens",
                ["pc", "laptops", "accessories", "electronics"],
                [".product-layout", ".product-thumb"], ["h4 a", ".name a", "h3 a", "h4"],
                [".price-new", ".price"], ["h4 a", ".name a", "a[href]"]),
    StoreConfig("numberone", "Number One Store", "https://numberonestore.net",
                "https://numberonestore.net/index.php?route=product/search&search={query}", "Al-Waha / Khalda",
                ["pc", "gaming", "laptops", "monitors", "accessories"],
                [".product-layout", ".product-thumb"], [".name a", "h4 a", "h3 a", ".name"],
                [".price-new", ".price"], [".name a", "h4 a", "a[href]"]),
    StoreConfig("smartsystems", "Smart Systems", "https://smartsystems.jo",
                "https://smartsystems.jo/index.php?route=product/search&search={query}", "Gardens",
                ["laptops", "pc", "accessories", "monitors"],
                [".product-layout", ".product-thumb"], [".name a", "h4 a", "h3 a", ".name"],
                [".price-new", ".price"], [".name a", "h4 a", "a[href]"]),
    StoreConfig("cse", "CSE Jordan", "https://cse.jo",
                "https://cse.jo/index.php?route=product/search&search={query}", "Tla' Al-Ali / Khalda",
                ["accessories", "pc", "gaming", "electronics"],
                [".product-layout", ".product-thumb"], ["h4 a", ".name a", "h3 a", "h4"],
                [".price-new", ".price"], ["h4 a", ".name a", "a[href]"]),
    StoreConfig("midteks", "MIDTeks", "https://midteks.com",
                "https://midteks.com/index.php?route=product/search&search={query}", "Shmeisani / Gardens",
                ["laptops", "pc", "accessories", "electronics"],
                [".product-thumb", ".product-layout"], ["h4 a", ".name a", "h3 a", "h4"],
                [".price-new", ".price"], ["h4 a", ".name a", "a[href]"]),
    # --- WooCommerce Stores ---
    StoreConfig("pccircle", "PC Circle", "https://pccircle.com",
                "https://pccircle.com/?s={query}&post_type=product", "Sports City / Univ. St",
                ["pc", "gaming", "laptops", "monitors", "accessories"],
                [".product-grid-item", ".wd-product", "div.product.type-product"],
                [".wd-entities-title a", ".woocommerce-loop-product__title", "h3 a", "h2 a"],
                ["ins .woocommerce-Price-amount", ".woocommerce-Price-amount", ".price"],
                [".wd-entities-title a", "a.product-image-link", "a[href]"]),
    StoreConfig("pcyard", "PC Yard", "https://store.pcyard.net",
                "https://store.pcyard.net/?s={query}&post_type=product", "Amman (New & Used)",
                ["pc", "gaming", "laptops", "monitors", "accessories"],
                ["div.product.type-product", ".product-grid-item", ".wd-product"],
                [".wd-entities-title a", ".woocommerce-loop-product__title", "h3 a", "h2 a"],
                ["ins .woocommerce-Price-amount", ".woocommerce-Price-amount", ".price"],
                [".wd-entities-title a", "a.product-image-link", "a[href]"]),
    StoreConfig("wetechjo", "WeTechJo", "https://wetechjo.com",
                "https://wetechjo.com/?s={query}&post_type=product", "Amman / Online",
                ["pc", "laptops", "gaming", "monitors", "accessories"],
                ["li.product", "div.product.type-product"],
                [".woocommerce-loop-product__title", "h2 a", "h3 a", "h2"],
                ["ins .woocommerce-Price-amount", ".woocommerce-Price-amount", ".price"],
                ["a.woocommerce-LoopProduct-link", "h2 a", "a[href]"]),
    StoreConfig("iservice", "iService Jordan", "https://iservicejo.com",
                "https://iservicejo.com/?s={query}&post_type=product", "Gardens (New & Used)",
                ["mobiles", "laptops", "pc", "gaming", "accessories", "electronics"],
                ["div.product.type-product", "li.product"],
                [".woocommerce-loop-product__title", ".wd-entities-title a", "h2 a", "h3 a"],
                ["ins .woocommerce-Price-amount", ".woocommerce-Price-amount", ".price"],
                ["a.woocommerce-LoopProduct-link", ".wd-entities-title a", "a[href]"]),
    StoreConfig("leaders", "Leaders Center", "https://leaders.jo",
                "https://leaders.jo/en/?s={query}&post_type=product", "Amman Branches",
                ["mobiles", "laptops", "electronics", "accessories"],
                ["div.product.type-product", "li.product"],
                [".wd-entities-title a", ".woocommerce-loop-product__title", "h3 a", "h2 a", "h3", "h2"],
                ["ins .woocommerce-Price-amount", ".woocommerce-Price-amount", ".price"],
                [".wd-entities-title a", "a.woocommerce-LoopProduct-link", "a[href]"]),
    StoreConfig("albadeel", "Albadeel Mobile", "https://albadeelstore.com",
                "https://albadeelstore.com/?s={query}&post_type=product", "Amman (8+ Branches)",
                ["mobiles", "accessories", "electronics"],
                ["div.product.type-product", "li.product"],
                [".woocommerce-loop-product__title", "h2 a", "h3 a"],
                ["ins .woocommerce-Price-amount", ".woocommerce-Price-amount", ".price"],
                ["a.woocommerce-LoopProduct-link", "h2 a", "a[href]"],
                decimal_comma_3=True),
    StoreConfig("officejo", "OfficeJo", "https://officejo.com",
                "https://officejo.com/?s={query}&post_type=product", "Amman / Online",
                ["laptops", "pc", "accessories", "electronics"],
                ["li.product", "div.product.type-product"],
                [".woocommerce-loop-product__title", "h2 a", "h3 a"],
                ["ins .woocommerce-Price-amount", ".woocommerce-Price-amount", ".price"],
                ["a.woocommerce-LoopProduct-link", "h2 a", "a[href]"]),
    StoreConfig("ammanzone", "AmmanZone", "https://ammanzone.com",
                "https://ammanzone.com/?s={query}&post_type=product", "Amman / Online",
                ["laptops", "electronics", "accessories"],
                ["div.product.type-product", "li.product"],
                [".woocommerce-loop-product__title", "h2 a", "h3 a"],
                ["ins .woocommerce-Price-amount", ".woocommerce-Price-amount", ".price"],
                ["a.woocommerce-LoopProduct-link", "h2 a", "a[href]"]),
    StoreConfig("yellowstore", "Yellow Store", "https://yellowstore.jo",
                "https://yellowstore.jo/?s={query}&post_type=product", "Online (Jordan)",
                ["accessories", "mobiles", "electronics"],
                ["li.product", "div.product.type-product"],
                [".woocommerce-loop-product__title", "h2 a", "h3 a"],
                ["ins .woocommerce-Price-amount", ".woocommerce-Price-amount", ".price"],
                ["a.woocommerce-LoopProduct-link", "h2 a", "a[href]"]),
    # --- Shopify Predictive Search JSON Stores ---
    StoreConfig("compume", "CompuMe", "https://www.compume.jo",
                "https://www.compume.jo/search/suggest.json?q={query}&resources[type]=product&resources[limit]=15",
                "Gardens", ["pc", "laptops", "gaming", "monitors", "accessories"],
                [], [], [], [], mode="shopify_json"),
    StoreConfig("sammanpc", "Alsamman Computers", "https://sammanpc.com",
                "https://sammanpc.com/search/suggest.json?q={query}&resources[type]=product&resources[limit]=15",
                "Amman & Irbid", ["pc", "laptops", "gaming", "monitors", "accessories"],
                [], [], [], [], mode="shopify_json"),
    StoreConfig("igeek", "iGeek Megastore", "https://igeekjo.com",
                "https://igeekjo.com/search/suggest.json?q={query}&resources[type]=product&resources[limit]=15",
                "Sweifieh & Gardens", ["gaming", "pc", "monitors", "accessories"],
                [], [], [], [], mode="shopify_json"),
    StoreConfig("gameon", "GameOn JO", "https://gameonjo.com",
                "https://gameonjo.com/search/suggest.json?q={query}&resources[type]=product&resources[limit]=15",
                "Sweifieh", ["gaming", "pc", "monitors", "accessories"],
                [], [], [], [], mode="shopify_json"),
    StoreConfig("estorejo", "Smart Cloud / eStore", "https://estorejo.com",
                "https://estorejo.com/search/suggest.json?q={query}&resources[type]=product&resources[limit]=15",
                "Khalda", ["mobiles", "laptops", "accessories", "electronics"],
                [], [], [], [], mode="shopify_json"),
    StoreConfig("cart", "Cart.jo (Jo-Cell)", "https://cart.jo",
                "https://cart.jo/search/suggest.json?q={query}&resources[type]=product&resources[limit]=15",
                "Online (Jordan)", ["laptops", "pc", "gaming", "mobiles", "electronics", "accessories"],
                [], [], [], [], mode="shopify_json"),
]

_SHOPS_CACHE: list[dict[str, str]] | None = None


def load_shops_directory() -> list[dict[str, str]]:
    global _SHOPS_CACHE
    if _SHOPS_CACHE is not None:
        return _SHOPS_CACHE
    shops: list[dict[str, str]] = []
    if SHOPS_CSV.exists():
        with SHOPS_CSV.open("r", encoding="utf-8-sig", newline="") as f:
            reader = csv.DictReader(f)
            for row in reader:
                shops.append({
                    "shop": (row.get("Shop") or "").strip(),
                    "category": (row.get("Category") or "").strip(),
                    "area": (row.get("Area") or "").strip(),
                    "what_they_sell": (row.get("What they sell") or "").strip(),
                    "address": (row.get("Area / address") or "").strip(),
                    "phone": (row.get("Phone") or "").strip(),
                    "website": (row.get("Website") or "").strip(),
                })
    _SHOPS_CACHE = shops
    return shops


def find_shop_info_for_domain(base_url: str) -> dict[str, str] | None:
    host = urlparse(base_url).netloc.lower().replace("www.", "")
    if not host:
        return None
    for shop in load_shops_directory():
        web = shop["website"].lower().replace("https://", "").replace("http://", "").replace("www.", "").strip("/")
        if web and (web == host or host.endswith(web) or web.endswith(host)):
            return shop
    return None


def parse_jod_price(raw_text: str, decimal_comma_3: bool = False) -> float | None:
    if not raw_text:
        return None
    cleaned = re.split(r"Ex\s*Tax", raw_text, flags=re.I)[0]
    cleaned = re.sub(r"\s*\.\s*", ".", cleaned)
    matches = re.findall(r"\d+(?:[.,]\d+)*", cleaned)
    if not matches:
        return None
    num_str = matches[0]
    if "," in num_str and "." in num_str:
        if num_str.rfind(",") > num_str.rfind("."):
            num_str = num_str.replace(".", "").replace(",", ".")
        else:
            num_str = num_str.replace(",", "")
    elif "," in num_str:
        if decimal_comma_3 and re.fullmatch(r"\d+,\d{3}", num_str):
            num_str = num_str.replace(",", ".")
        elif re.fullmatch(r"\d+,\d{1,2}", num_str):
            num_str = num_str.replace(",", ".")
        else:
            num_str = num_str.replace(",", "")
    elif re.fullmatch(r"\d{1,3}(?:\.\d{3})+", num_str):
        if re.fullmatch(r"\d+\.\d{3}", num_str) and (decimal_comma_3 or float(num_str) >= 1.0):
            frac = num_str.split(".")[1]
            if not frac.endswith("0"):
                num_str = num_str.replace(".", "")
        else:
            num_str = num_str.replace(".", "")
    try:
        val = float(num_str)
        return round(val, 2) if val > 0 else None
    except ValueError:
        return None


def detect_condition(text: str) -> str:
    low = text.lower()
    for kw in USED_KEYWORDS:
        if kw in low:
            return "used/refurbished"
    return "new"


def detect_in_stock(card_text: str) -> bool:
    low = card_text.lower()
    out_phrases = ["out of stock", "sold out", "غير متوفر", "نفذت الكمية"]
    return not any(p in low for p in out_phrases)


def compute_relevance(query: str, title: str) -> float:
    q_tokens = [t for t in re.findall(r"[a-z0-9]+", query.lower()) if len(t) > 1]
    t_low = title.lower()
    if not q_tokens:
        return 0.0
    matched = sum(1 for tok in q_tokens if tok in t_low)
    score = matched / len(q_tokens)

    q_low = query.lower()
    user_wants_accessory = any(ak in q_low for ak in ACCESSORY_KEYWORDS)
    if not user_wants_accessory and any(ak in t_low for ak in ACCESSORY_KEYWORDS):
        score *= 0.35

    if q_low in t_low:
        score += 0.25

    return round(min(score, 1.5), 3)


def _extract_image(card: Any, base_url: str) -> str | None:
    img = card.select_one("img")
    if not img:
        return None
    src = img.get("data-src") or img.get("data-lazy-src") or img.get("src") or ""
    if not src or src.startswith("data:"):
        return None
    return urljoin(base_url, src)


def parse_store_html(store: StoreConfig, html: str, query: str, engine: str = "httpx+bs4") -> list[dict[str, Any]]:
    soup = BeautifulSoup(html, "html.parser")
    cards = []
    for sel in store.card_selectors:
        cards = soup.select(sel)
        if cards:
            break

    shop_info = find_shop_info_for_domain(store.base_url)
    results: list[dict[str, Any]] = []
    seen_urls: set[str] = set()

    for card in cards[:30]:
        title_el = None
        for sel in store.title_selectors:
            title_el = card.select_one(sel)
            if title_el and title_el.get_text(strip=True):
                break
        if not title_el:
            continue

        title = title_el.get_text(" ", strip=True)
        if not title or len(title) < 3:
            continue

        price_el = None
        for sel in store.price_selectors:
            price_el = card.select_one(sel)
            if price_el and price_el.get_text(strip=True):
                break
        price_raw = price_el.get_text(" ", strip=True) if price_el else ""
        price_jod = parse_jod_price(price_raw, decimal_comma_3=store.decimal_comma_3)

        link_el = None
        for sel in store.link_selectors:
            link_el = card.select_one(sel)
            if link_el and link_el.get("href"):
                break
        href = link_el.get("href", "") if link_el else ""
        full_url = urljoin(store.base_url, href) if href else store.base_url

        if full_url in seen_urls:
            continue
        seen_urls.add(full_url)

        card_text = card.get_text(" ", strip=True)
        rel = compute_relevance(query, title)
        if rel < 0.35:
            continue

        results.append({
            "source": "jordan",
            "title": title,
            "price_jod": price_jod,
            "price_raw": price_raw,
            "currency": "JOD",
            "store": store.name,
            "store_id": store.id,
            "store_area": store.area,
            "shop_address": shop_info["address"] if shop_info else store.area,
            "shop_phone": shop_info["phone"] if shop_info else "",
            "condition": detect_condition(title + " " + card_text[:200]),
            "in_stock": detect_in_stock(card_text),
            "url": full_url,
            "image_url": _extract_image(card, store.base_url),
            "relevance": rel,
            "engine": engine,
        })

    return results


def parse_shopify_json(store: StoreConfig, data: dict[str, Any], query: str) -> list[dict[str, Any]]:
    products = data.get("resources", {}).get("results", {}).get("products", [])
    shop_info = find_shop_info_for_domain(store.base_url)
    results: list[dict[str, Any]] = []
    seen_urls: set[str] = set()

    for p in products:
        title = (p.get("title") or "").strip()
        if not title or len(title) < 3:
            continue
        rel = compute_relevance(query, title)
        if rel < 0.35:
            continue
        href = p.get("url") or ""
        clean_href = href.split("?")[0] if href else ""
        full_url = urljoin(store.base_url, clean_href) if clean_href else store.base_url
        if full_url in seen_urls:
            continue
        seen_urls.add(full_url)

        price_str = str(p.get("price") or "").strip()
        try:
            price_val = round(float(price_str), 2) if price_str else None
            if price_val is not None and price_val <= 0:
                price_val = None
        except ValueError:
            price_val = parse_jod_price(price_str)

        available = p.get("available", True)
        body = str(p.get("body") or "")[:200]
        img = p.get("image") or p.get("featured_image", {}).get("url") if isinstance(p.get("featured_image"), dict) else p.get("image")
        if isinstance(img, str) and img.startswith("//"):
            img = "https:" + img

        results.append({
            "source": "jordan",
            "title": title,
            "price_jod": price_val,
            "price_raw": f"{price_str} JOD" if price_str else "",
            "currency": "JOD",
            "store": store.name,
            "store_id": store.id,
            "store_area": store.area,
            "shop_address": shop_info["address"] if shop_info else store.area,
            "shop_phone": shop_info["phone"] if shop_info else "",
            "condition": detect_condition(title + " " + body),
            "in_stock": bool(available),
            "url": full_url,
            "image_url": img if isinstance(img, str) else None,
            "relevance": rel,
            "engine": "shopify-json",
        })
    return results


async def fetch_with_obscura(url: str) -> str | None:
    """Fallback JS fetch using Obscura stealth headless browser when available."""
    exe = str(OBSCURA_BIN) if OBSCURA_BIN.exists() else shutil.which("obscura")
    if not exe:
        return None
    try:
        proc = await asyncio.create_subprocess_exec(
            exe, "fetch", url, "--stealth", "--dump", "html", "--quiet",
            stdout=asyncio.subprocess.PIPE,
            stderr=asyncio.subprocess.PIPE,
        )
        stdout, _ = await asyncio.wait_for(proc.communicate(), timeout=22.0)
        if proc.returncode == 0 and stdout:
            return stdout.decode("utf-8", errors="ignore")
    except Exception:
        return None
    return None


async def _fetch_store_single(
    client: httpx.AsyncClient,
    store: StoreConfig,
    subquery: str,
    semaphore: asyncio.Semaphore,
) -> tuple[str, list[dict[str, Any]], str | None]:
    url = store.search_url.format(query=quote_plus(subquery))
    async with semaphore:
        try:
            resp = await client.get(url, headers=HEADERS, follow_redirects=True, timeout=8.0)
            if resp.status_code != 200:
                return store.id, [], f"HTTP {resp.status_code}"
            if store.mode == "shopify_json":
                items = parse_shopify_json(store, resp.json(), subquery)
            else:
                items = parse_store_html(store, resp.text, subquery, engine="httpx+bs4")
            return store.id, items, None
        except Exception as exc:
            return store.id, [], f"{type(exc).__name__}"


async def search_jordan_stores(
    query: str,
    category: str = "all",
    max_price: float | None = None,
    min_price: float | None = None,
    condition: str = "any",
    limit: int = 35,
    use_obscura_fallback: bool = False,
) -> dict[str, Any]:
    plan = build_query_plan(query, category)
    target_stores = (
        [s for s in STORES if plan.category in s.categories]
        if plan.category and plan.category != "all"
        else list(STORES)
    )

    semaphore = asyncio.Semaphore(25)
    all_raw: list[dict[str, Any]] = []
    errors: dict[str, str] = {}
    stores_ok: set[str] = set()

    async with httpx.AsyncClient(http2=False) as client:
        tasks = [
            _fetch_store_single(client, store, subq, semaphore)
            for store in target_stores
            for subq in plan.subqueries
        ]
        outcomes = await asyncio.gather(*tasks)

    for sid, items, err in outcomes:
        if err:
            if sid not in stores_ok:
                errors[sid] = err
        else:
            stores_ok.add(sid)
            errors.pop(sid, None)
            all_raw.extend(items)

    # Optional Obscura stealth fallback for failed HTML stores (up to 3 to stay fast)
    if use_obscura_fallback and errors:
        store_map = {s.id: s for s in target_stores}
        for sid in list(errors.keys())[:3]:
            st = store_map[sid]
            if st.mode != "html":
                continue
            html = await fetch_with_obscura(st.search_url.format(query=quote_plus(plan.subqueries[0])))
            if html:
                parsed = parse_store_html(st, html, plan.subqueries[0], engine="obscura")
                if parsed:
                    all_raw.extend(parsed)
                    stores_ok.add(sid)
                    errors.pop(sid, None)

    ranked = score_and_rank_results(
        all_raw,
        plan=plan,
        max_price=max_price,
        min_price=min_price,
        condition=condition,
    )

    return {
        "query": plan.original_query,
        "expanded_subqueries": plan.subqueries,
        "is_general_query": plan.is_general_query,
        "category": plan.category,
        "currency": "JOD",
        "stores_queried": len(target_stores),
        "stores_succeeded": len(stores_ok),
        "store_errors": errors,
        "total_matches": len(ranked["results"]),
        "best_overall": ranked["best_overall"],
        "best_new": ranked["best_new"],
        "best_used": ranked["best_used"],
        "alternatives": ranked["alternatives"],
        "results": ranked["results"][:limit],
    }
