"""
Deterministic (Zero-AI) Temu Deals Vetting, Bait Detection, Unit Price,
and Jordan Feb 2026 Landed-Cost Engine.

Strictly follows the temu-deals skill guardrails:
  - Read-only, never enters credentials or payment details.
  - NEVER solves, waits out, or bypasses CAPTCHAs or anti-bot verification gates.
  - Provides canonical Temu desktop/mobile links, deterministic Pass 1 & Pass 2
    vetting, Jordan landed-cost math, and live cross-comparison against local
    Jordan tech stores.
"""

from __future__ import annotations

import re
from typing import Any
from urllib.parse import parse_qsl, quote_plus, urlencode, urlparse, urlunparse

from .spec_engine import extract_specs

USD_TO_JOD = 0.709
JORDAN_PARCEL_CIF_LIMIT_JOD = 200.0
JORDAN_GST_RATE = 0.16
JORDAN_MIN_PARCEL_FEE_JOD = 5.0
TEMU_MIN_CHECKOUT_JOD = 15.0

BAIT_PATTERNS: list[tuple[str, str]] = [
    (r"\b(empty\s*case|case\s*only|shell\s*only|box\s*only|cover\s*only)\b", "Possible bait: case/shell only"),
    (r"\b(refill|replacement\s*(tip|pad|strap|cable|head)|spare\s*part)\b", "Possible bait: refill or spare part"),
    (r"\b(1\s*pc\b|single\s*piece|only\s*1\b)\b", "Check pack count: single piece listing"),
    (r"\b(dummy|replica|display\s*model|prop|toy\s*model)\b", "High risk: dummy/replica item"),
    (r"\b(sticker|decal|skin\s*only|dust\s*plug)\b", "Possible bait: accessory sticker/plug"),
    (r"\b(bracket|mount|stand|holder|riser\s*cable)\b", "Accessory item — verify not teaser for main hardware"),
]

HIGH_RISK_TEMU_TECH_PATTERNS = [
    r"\b(rtx|gtx|radeon|rx\s*\d{3,4}|gpu|graphics\s*card)\b",
    r"\b(iphone|macbook|playstation|ps5|xbox|nintendo\s*switch)\b",
    r"\b(ssd|nvme|microsd|flash\s*drive|usb\s*\d+tb)\b",
    r"\b(cpu|ryzen|core\s*i[3579]|motherboard|psu|power\s*supply)\b",
]


def build_temu_search_urls(query: str) -> dict[str, str]:
    q = quote_plus(query.strip())
    return {
        "top_selling": f"https://www.temu.com/search_result.html?search_key={q}",
        "price_low_to_high": f"https://www.temu.com/search_result.html?search_key={q}&sort_type=2",
    }


def sanitize_temu_url(url: str) -> str:
    """Keep canonical temu.com URL while stripping noisy tracking params only when safe."""
    url = (url or "").strip()
    if not url:
        return ""
    parsed = urlparse(url)
    if "temu.com" not in parsed.netloc.lower():
        return url
    # Keep essential SKU / goods_id identifiers, drop pure ad-click params
    keep_keys = {"goods_id", "search_key", "sort_type", "spec_id", "sku_id"}
    kept = [(k, v) for k, v in parse_qsl(parsed.query) if k in keep_keys]
    return urlunparse((parsed.scheme or "https", parsed.netloc, parsed.path, "", urlencode(kept), ""))


def extract_pack_count(title: str, explicit_count: int | None = None) -> int:
    if explicit_count is not None and explicit_count >= 1:
        return explicit_count
    low = title.lower()
    patterns = [
        r"\b(\d{1,3})[\s-]*(?:pcs?|pieces?|pack|packs|pk|pairs?|sets?|units?|rolls?|sheets?|count|ct)\b",
        r"\bpack[\s-]*of[\s-]*(\d{1,3})\b",
        r"\bset[\s-]*of[\s-]*(\d{1,3})\b",
        r"\b(\d{1,2})[\s-]*x\s*(?!\d)",
    ]
    for pat in patterns:
        m = re.search(pat, low)
        if m:
            val = int(m.group(1))
            if 1 <= val <= 500:
                return val
    return 1


def to_jod(price: float, currency: str) -> float:
    cur = (currency or "JOD").upper().strip()
    if cur == "USD":
        return round(price * USD_TO_JOD, 2)
    return round(price, 2)


def compute_jordan_landed_cost(
    price_jod: float,
    duties_bundled: bool = False,
) -> dict[str, Any]:
    """
    Jordan Feb 2026 personal parcel framing (from temu-deals skill):
      - Parcels <= 200 JOD CIF: 0% customs duty + 16% GST with 5.000 JOD minimum per parcel.
      - Parcels > 200 JOD CIF: full customs assessment applies; verify live before buying.
    """
    notes: list[str] = []
    if price_jod < TEMU_MIN_CHECKOUT_JOD:
        notes.append(
            f"Below Temu minimum checkout (~{TEMU_MIN_CHECKOUT_JOD:.0f} JOD) — filler items could inflate true spend."
        )

    if duties_bundled:
        est_tax = 0.0
        landed = round(price_jod, 2)
        notes.append("Duties/taxes marked as bundled at checkout — confirm on final Temu checkout screen.")
    elif price_jod <= JORDAN_PARCEL_CIF_LIMIT_JOD:
        est_tax = round(max(JORDAN_MIN_PARCEL_FEE_JOD, price_jod * JORDAN_GST_RATE), 2)
        landed = round(price_jod + est_tax, 2)
        notes.append(
            f"Jordan Feb 2026 rule (<=200 JOD CIF): 0% customs + 16% GST (min 5.00 JOD) -> est. +{est_tax:.2f} JOD."
        )
    else:
        est_tax = round(price_jod * 0.25, 2)  # Conservative placeholder flag; user must verify live
        landed = round(price_jod + est_tax, 2)
        notes.append(
            "Exceeds 200 JOD personal parcel CIF threshold — full Jordan customs + 16% GST apply. Verify live before buying."
        )

    return {
        "base_price_jod": round(price_jod, 2),
        "estimated_tax_jod": est_tax,
        "estimated_landed_jod": landed,
        "duties_bundled": duties_bundled,
        "exceeds_200_jod_limit": price_jod > JORDAN_PARCEL_CIF_LIMIT_JOD,
        "below_min_checkout": price_jod < TEMU_MIN_CHECKOUT_JOD,
        "notes": notes,
    }


def vet_temu_item(
    title: str,
    shown_price: float,
    real_sku_price: float | None = None,
    currency: str = "JOD",
    pack_count: int | None = None,
    rating: float | None = None,
    sold_count: int | None = None,
    url: str = "",
    duties_bundled: bool = False,
    budget_jod: float | None = None,
    local_jordan_best_jod: float | None = None,
    local_jordan_store: str | None = None,
) -> dict[str, Any]:
    """
    Runs Pass 1 + Pass 2 deterministic vetting on a Temu listing:
      - Bait variant & grid-vs-real teaser price check
      - True unit price
      - Jordan landed cost
      - Local Jordan comparison + Buy / Compare Locally / Skip verdict
    """
    effective_price = real_sku_price if (real_sku_price is not None and real_sku_price > 0) else shown_price
    grid_jod = to_jod(shown_price, currency)
    real_jod = to_jod(effective_price, currency)
    units = extract_pack_count(title, pack_count)
    unit_price_jod = round(real_jod / max(units, 1), 3)

    risk_flags: list[str] = []
    risk_score = 0  # 0 (clean) .. 100 (avoid)
    low = title.lower()

    # 1. Bait keyword scan
    for pat, msg in BAIT_PATTERNS:
        if re.search(pat, low):
            risk_flags.append(msg)
            risk_score += 22

    # 2. Teaser price jump check (grid vs real SKU)
    jump_pct = 0.0
    if real_sku_price is not None and shown_price > 0 and real_sku_price > shown_price * 1.15:
        jump_pct = round(((real_sku_price - shown_price) / shown_price) * 100.0, 1)
        risk_flags.append(f"Teaser price jump: +{jump_pct:.0f}% when selecting real SKU ({grid_jod:.2f} -> {real_jod:.2f} JOD)")
        risk_score += 28 if jump_pct >= 35 else 15

    # 3. High-risk counterfeits / warranty-heavy electronics on Temu
    is_major_hardware = any(re.search(p, low) for p in HIGH_RISK_TEMU_TECH_PATTERNS)
    if is_major_hardware:
        risk_flags.append("Major PC/storage/phone hardware: high fake-spec or zero local warranty risk on Temu")
        risk_score += 30

    # 4. Rating & sold bracket checks
    if rating is None:
        risk_flags.append("Unrated / rating not verified")
        risk_score += 12
    elif rating < 4.2:
        risk_flags.append(f"Low rating ({rating:.1f}/5.0) — check 1-star photo reviews")
        risk_score += 25

    if sold_count is not None and sold_count < 20:
        risk_flags.append(f"Low sold bracket ({sold_count} sold)")
        risk_score += 10

    landed = compute_jordan_landed_cost(real_jod, duties_bundled=duties_bundled)
    specs = extract_specs(title)

    over_budget = budget_jod is not None and landed["estimated_landed_jod"] > budget_jod
    if over_budget:
        risk_flags.append(f"Over budget after Jordan landed cost ({landed['estimated_landed_jod']:.2f} > {budget_jod:.2f} JOD)")
        risk_score += 20

    # Local Jordan comparison
    local_delta_jod: float | None = None
    if local_jordan_best_jod is not None and local_jordan_best_jod > 0:
        local_delta_jod = round(local_jordan_best_jod - landed["estimated_landed_jod"], 2)

    # Deterministic verdict: Buy / Compare Locally / Skip
    if risk_score >= 55 or over_budget:
        verdict = "Skip"
        verdict_reason = "High bait/fake-spec risk or exceeds budget after landed cost."
    elif is_major_hardware:
        verdict = "Compare Locally"
        verdict_reason = "Core hardware/storage is safer in Amman/Irbid with local warranty unless savings are verified."
    elif local_delta_jod is not None:
        if local_delta_jod <= 4.0:
            verdict = "Compare Locally"
            verdict_reason = (
                f"Local Jordan price ({local_jordan_best_jod:.2f} JOD at {local_jordan_store or 'local shop'}) "
                "is within 4 JOD of Temu landed cost — local pickup & warranty win."
            )
        elif risk_score >= 25:
            verdict = "Compare Locally"
            verdict_reason = "Moderate risk flags — verify real SKU photos and compare against Amman stores."
        else:
            verdict = "Buy"
            verdict_reason = (
                f"Clean vetting & saves ~{local_delta_jod:.2f} JOD vs local Jordan ({local_jordan_best_jod:.2f} JOD)."
            )
    elif risk_score >= 25 or landed["exceeds_200_jod_limit"]:
        verdict = "Compare Locally"
        verdict_reason = "Verify SKU specs, photo reviews, and local Jordan pricing before ordering."
    else:
        verdict = "Buy"
        verdict_reason = "Clean deterministic check with strong unit value and low bait risk."

    # Value score (0..100) for ranking multiple vetted Temu items
    rating_bonus = (rating or 4.3) * 8.0
    price_penalty = min(35.0, landed["estimated_landed_jod"] * 0.15)
    value_score = round(max(5.0, min(99.0, 68.0 + rating_bonus - risk_score * 0.7 - price_penalty * 0.3)), 1)

    manual_checks = [
        "Open the winning link in the Temu mobile app before checkout to check app-only coupons or credit-back offers.",
        "Confirm whether credit promo requires a minimum future spend vs a straight instant discount.",
        "Verify the exact selected SKU swatch & quantity on the final cart screen.",
        "Watch Temu's 30-day price adjustment window after ordering.",
    ]

    return {
        "source": "temu",
        "title": title.strip(),
        "url": sanitize_temu_url(url),
        "currency_input": currency.upper(),
        "grid_price_jod": grid_jod,
        "real_sku_price_jod": real_jod,
        "price_jump_pct": jump_pct,
        "pack_count": units,
        "unit_price_jod": unit_price_jod,
        "rating": rating,
        "sold_count": sold_count,
        "landed_cost": landed,
        "spec_tags": specs["spec_tags"],
        "risk_score": min(100, risk_score),
        "risk_flags": risk_flags,
        "verdict": verdict,
        "verdict_reason": verdict_reason,
        "value_score": value_score,
        "local_jordan_best_jod": local_jordan_best_jod,
        "local_jordan_store": local_jordan_store,
        "local_savings_jod": local_delta_jod,
        "manual_checks": manual_checks,
    }


def parse_pasted_temu_text(
    raw_text: str,
    default_currency: str = "JOD",
    budget_jod: float | None = None,
    local_jordan_best_jod: float | None = None,
    local_jordan_store: str | None = None,
) -> list[dict[str, Any]]:
    """
    Deterministic parser for text/cards copied by the user from their signed-in Temu browser tab.
    Accepts lines like:
      Title | 12.50 JOD | 4.8 | 2.1K+ sold | https://www.temu.com/...
    or freeform blocks containing prices (JOD/JD/$), ratings, sold counts, and links.
    """
    results: list[dict[str, Any]] = []
    if not raw_text or not raw_text.strip():
        return results

    lines = [ln.strip() for ln in raw_text.splitlines() if ln.strip()]
    for ln in lines:
        # Pipe-separated quick format
        if "|" in ln:
            parts = [p.strip() for p in ln.split("|")]
            title = parts[0]
            price_match = re.search(r"(\d+(?:\.\d{1,3})?)", parts[1] if len(parts) > 1 else "")
            if not price_match or len(title) < 3:
                continue
            price_val = float(price_match.group(1))
            cur = "USD" if ("$" in ln or "usd" in ln.lower()) else default_currency
            rating_val = None
            sold_val = None
            url_val = ""
            for p in parts[2:]:
                if p.startswith("http"):
                    url_val = p
                elif re.search(r"\bsold\b", p, re.I):
                    sold_val = _parse_sold_count(p)
                elif re.fullmatch(r"[0-5](?:\.\d)?", p):
                    rating_val = float(p)
            results.append(
                vet_temu_item(
                    title=title,
                    shown_price=price_val,
                    real_sku_price=price_val,
                    currency=cur,
                    rating=rating_val,
                    sold_count=sold_val,
                    url=url_val,
                    budget_jod=budget_jod,
                    local_jordan_best_jod=local_jordan_best_jod,
                    local_jordan_store=local_jordan_store,
                )
            )
            continue

        # Freeform single-line card text with price
        price_m = re.search(r"(?:JOD|JD|\$|USD)\s*(\d+(?:\.\d{1,2})?)|(\d+(?:\.\d{1,2})?)\s*(?:JOD|JD|د\.أ)", ln, re.I)
        if price_m:
            price_val = float(price_m.group(1) or price_m.group(2))
            cur = "USD" if ("$" in ln or "usd" in ln.lower()) else default_currency
            url_m = re.search(r"https?://\S+", ln)
            url_val = url_m.group(0) if url_m else ""
            title = re.sub(r"https?://\S+", "", ln)
            title = re.sub(r"(?:JOD|JD|\$|USD)\s*\d+(?:\.\d{1,2})?|\d+(?:\.\d{1,2})?\s*(?:JOD|JD|د\.أ)", "", title, flags=re.I)
            title = " ".join(title.split()).strip(" -–|,")
            if len(title) >= 4:
                results.append(
                    vet_temu_item(
                        title=title,
                        shown_price=price_val,
                        real_sku_price=price_val,
                        currency=cur,
                        sold_count=_parse_sold_count(ln),
                        url=url_val,
                        budget_jod=budget_jod,
                        local_jordan_best_jod=local_jordan_best_jod,
                        local_jordan_store=local_jordan_store,
                    )
                )

    results.sort(key=lambda x: (-x["value_score"], x["landed_cost"]["estimated_landed_jod"]))
    return results


def _parse_sold_count(text: str) -> int | None:
    m = re.search(r"(\d+(?:\.\d+)?)\s*(k)?\+?\s*sold", text, re.I)
    if not m:
        return None
    val = float(m.group(1))
    if m.group(2):
        val *= 1000
    return int(val)


def build_temu_search_response(
    query: str,
    vetted_matches: list[dict[str, Any]],
    budget_jod: float | None = None,
    local_jordan_best_jod: float | None = None,
    local_jordan_store: str | None = None,
) -> dict[str, Any]:
    """
    Constructs the Temu panel response for a search query.
    Strictly adheres to temu-deals safety guardrails:
      - Never automates/bypasses Temu login or anti-bot walls.
      - Re-evaluates saved/vetted Temu listings against the current budget &
        live Jordan best price, and returns direct canonical Temu search links
        for Pass 1/Pass 2 browsing + instant paste-to-vet.
    """
    urls = build_temu_search_urls(query)
    re_evaluated: list[dict[str, Any]] = []
    for row in vetted_matches:
        vetted = vet_temu_item(
            title=row["title"],
            shown_price=row["grid_price_jod"],
            real_sku_price=row["real_sku_price_jod"],
            currency="JOD",
            pack_count=row.get("pack_count", 1),
            rating=row.get("rating"),
            sold_count=row.get("sold_count"),
            url=row.get("url", ""),
            duties_bundled=bool(row.get("duties_bundled", False)),
            budget_jod=budget_jod,
            local_jordan_best_jod=local_jordan_best_jod,
            local_jordan_store=local_jordan_store,
        )
        vetted["id"] = row.get("id")
        vetted["created_at"] = row.get("created_at")
        if budget_jod is None or vetted["landed_cost"]["estimated_landed_jod"] <= budget_jod:
            re_evaluated.append(vetted)

    re_evaluated.sort(key=lambda x: (-x["value_score"], x["landed_cost"]["estimated_landed_jod"]))

    is_major_hw = any(re.search(p, query.lower()) for p in HIGH_RISK_TEMU_TECH_PATTERNS)
    advisory = (
        "Temu requires an active signed-in session for live personalized JOD pricing and protects automated scraping with anti-bot checks. "
        "Open the direct Temu link below in your browser/app, then paste any listing or search results into the No-AI Temu Vetter to catch bait variants, compute true unit price, and run the Jordan Feb 2026 landed-cost comparison."
    )
    if is_major_hw:
        advisory = (
            "Core PC/phone/storage hardware carries high counterfeit & zero local warranty risk on Temu — compare carefully against Amman/Irbid stores first. "
            + advisory
        )

    return {
        "query": query,
        "status": "vetted_and_ready" if re_evaluated else "signed_in_session_required",
        "gate_policy": "No-bypass compliant (per temu-deals guardrail)",
        "advisory": advisory,
        "search_urls": urls,
        "jordan_tax_rule": {
            "cif_threshold_jod": JORDAN_PARCEL_CIF_LIMIT_JOD,
            "customs_duty_under_limit": "0%",
            "gst_rate": "16%",
            "minimum_parcel_fee_jod": JORDAN_MIN_PARCEL_FEE_JOD,
            "min_checkout_warning_jod": TEMU_MIN_CHECKOUT_JOD,
        },
        "vetted_count": len(re_evaluated),
        "best_temu_pick": re_evaluated[0] if re_evaluated else None,
        "results": re_evaluated,
    }
