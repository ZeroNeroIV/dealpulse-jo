"""
Deterministic (Zero-AI) Spec Extraction, Query Expansion, Bait Filtering,
Value Scoring, and 3-Alternative Recommendation Engine.
"""

from __future__ import annotations

import re
from dataclasses import dataclass, field
from typing import Any

# General category -> deterministic search sub-queries so broad terms like
# "GPU" or "SSD" find actual hardware models across OpenCart/WooCommerce/Shopify stores.
GENERAL_QUERY_EXPANSIONS: dict[str, dict[str, Any]] = {
    "gpu": {
        "category": "pc",
        "subqueries": ["RTX", "RX"],
        "required_pattern": r"\b(rtx|gtx|rx\s*\d{3,4}|radeon|geforce|arc\s*[ab]\d{3}|graphics\s*card|vga)\b",
        "forbidden_pattern": r"\b(processor|motherboard|power\s*supply|psu|monitor|cooling|cooler|waterblock|case|chassis|fan|chair|desk)\b",
        "exclude_prebuilt_pc": True,
        "min_plausible_jod": 85.0,
    },
    "graphics card": {
        "category": "pc",
        "subqueries": ["RTX", "RX"],
        "required_pattern": r"\b(rtx|gtx|rx\s*\d{3,4}|radeon|geforce|arc\s*[ab]\d{3}|graphics\s*card|vga)\b",
        "forbidden_pattern": r"\b(processor|motherboard|power\s*supply|psu|monitor|cooling|cooler|case|chassis)\b",
        "exclude_prebuilt_pc": True,
        "min_plausible_jod": 85.0,
    },
    "video card": {
        "category": "pc",
        "subqueries": ["RTX", "RX"],
        "required_pattern": r"\b(rtx|gtx|rx\s*\d{3,4}|radeon|geforce|arc\s*[ab]\d{3}|graphics\s*card|vga)\b",
        "forbidden_pattern": r"\b(processor|motherboard|power\s*supply|psu|monitor|cooler|case)\b",
        "exclude_prebuilt_pc": True,
        "min_plausible_jod": 85.0,
    },
    "cpu": {
        "category": "pc",
        "subqueries": ["Ryzen", "Core i5", "Core i7"],
        "required_pattern": r"\b(ryzen|core\s*i[3579]|core\s*ultra|threadripper|xeon|processor|cpu)\b",
        "forbidden_pattern": r"\b(motherboard|cooler|cooling|liquid|aio|paste|fan|case|rtx|rx\s*\d)\b",
        "exclude_prebuilt_pc": True,
        "min_plausible_jod": 45.0,
    },
    "processor": {
        "category": "pc",
        "subqueries": ["Ryzen", "Core i5", "Core i7"],
        "required_pattern": r"\b(ryzen|core\s*i[3579]|core\s*ultra|threadripper|xeon|processor|cpu)\b",
        "forbidden_pattern": r"\b(motherboard|cooler|cooling|liquid|aio|paste|fan|case|rtx|rx\s*\d)\b",
        "exclude_prebuilt_pc": True,
        "min_plausible_jod": 45.0,
    },
    "monitor": {
        "category": "monitors",
        "subqueries": ["Monitor", "Gaming Monitor"],
        "required_pattern": r"\b(monitor|hz|oled|ips|qhd|uhd|curved)\b",
        "forbidden_pattern": r"\b(arm|mount|stand|bracket|cable|light\s*bar|laptop|notebook|tablet)\b",
        "exclude_prebuilt_pc": True,
        "min_plausible_jod": 55.0,
    },
    "laptop": {
        "category": "laptops",
        "subqueries": ["Laptop", "ThinkPad", "ASUS TUF"],
        "required_pattern": r"\b(laptop|notebook|macbook|thinkpad|vivobook|ideapad|tuf|loq|rog|katana|victus|omen|nitro|zenbook|inspiron|latitude|elitebook|probook|pavilion|surface)\b",
        "forbidden_pattern": r"\b(bag|backpack|sleeve|cooling\s*pad|charger|adapter|stand|skin|battery)\b",
        "exclude_prebuilt_pc": False,
        "min_plausible_jod": 180.0,
    },
    "gaming laptop": {
        "category": "laptops",
        "subqueries": ["Gaming Laptop", "ASUS TUF", "Lenovo LOQ"],
        "required_pattern": r"\b(laptop|notebook|tuf|loq|rog|katana|cyborg|victus|omen|nitro|predator|legion|helios|strix|zephyrus|thin|stealth)\b",
        "forbidden_pattern": r"\b(bag|backpack|sleeve|cooling\s*pad|charger|stand|chair|desk)\b",
        "exclude_prebuilt_pc": False,
        "min_plausible_jod": 380.0,
    },
    "ssd": {
        "category": "pc",
        "subqueries": ["NVMe SSD", "SSD 1TB"],
        "required_pattern": r"\b(ssd|nvme|m\.2|solid\s*state)\b",
        "forbidden_pattern": r"\b(enclosure|heatsink|adapter|laptop|desktop|gaming\s*pc)\b",
        "exclude_prebuilt_pc": True,
        "min_plausible_jod": 18.0,
    },
    "ram": {
        "category": "pc",
        "subqueries": ["DDR5", "DDR4"],
        "required_pattern": r"\b(ddr[345]|ram|dimm|sodimm|memory)\b",
        "forbidden_pattern": r"\b(rtx|gtx|rx\s*\d|laptop|phone|iphone|galaxy|tablet|motherboard|vga|graphics)\b",
        "exclude_prebuilt_pc": True,
        "min_plausible_jod": 15.0,
    },
    "phone": {
        "category": "mobiles",
        "subqueries": ["iPhone", "Galaxy S", "Xiaomi"],
        "required_pattern": r"\b(iphone|galaxy|pixel|xiaomi|redmi|poco|oneplus|honor|huawei|oppo|realme|nothing\s*phone|motorola)\b",
        "forbidden_pattern": r"\b(case|cover|glass|protector|charger|cable|watch|buds|earbuds|airpods|ipad|tab)\b",
        "exclude_prebuilt_pc": False,
        "min_plausible_jod": 70.0,
    },
    "smartphone": {
        "category": "mobiles",
        "subqueries": ["iPhone", "Galaxy S", "Xiaomi"],
        "required_pattern": r"\b(iphone|galaxy|pixel|xiaomi|redmi|poco|oneplus|honor|huawei|oppo|realme|motorola)\b",
        "forbidden_pattern": r"\b(case|cover|glass|protector|charger|cable|watch|buds|airpods|ipad|tab)\b",
        "exclude_prebuilt_pc": False,
        "min_plausible_jod": 70.0,
    },
    "console": {
        "category": "gaming",
        "subqueries": ["PS5", "Nintendo Switch", "Xbox Series"],
        "required_pattern": r"\b(ps5|playstation\s*5|nintendo\s*switch|xbox\s*series|steam\s*deck|rog\s*ally)\b",
        "forbidden_pattern": r"\b(controller|dualsense|skin|cover|stand|dock|charger|headset|game\s*disc|gift\s*card)\b",
        "exclude_prebuilt_pc": False,
        "min_plausible_jod": 140.0,
    },
    "headset": {
        "category": "accessories",
        "subqueries": ["Gaming Headset", "Headset"],
        "required_pattern": r"\b(headset|headphone|headphones|cloud\s*ii|cloud\s*iii|arctis|kraken|blackshark|barracuda)\b",
        "forbidden_pattern": r"\b(stand|holder|earpad|cushion|cable|splitter)\b",
        "exclude_prebuilt_pc": False,
        "min_plausible_jod": 12.0,
    },
    "keyboard": {
        "category": "accessories",
        "subqueries": ["Mechanical Keyboard", "Gaming Keyboard"],
        "required_pattern": r"\b(keyboard|mechanical|60%|65%|75%|tkl)\b",
        "forbidden_pattern": r"\b(keycap|switch\s*pack|wrist\s*rest|lube|puller|cable|cover)\b",
        "exclude_prebuilt_pc": False,
        "min_plausible_jod": 12.0,
    },
    "mouse": {
        "category": "accessories",
        "subqueries": ["Gaming Mouse", "Logitech G"],
        "required_pattern": r"\b(mouse|superlight|deathadder|viper|basilisk|g502|g305|aerox|model\s*o)\b",
        "forbidden_pattern": r"\b(mousepad|mouse\s*pad|skate|grip|tape|bungee|receiver|keyboard)\b",
        "exclude_prebuilt_pc": False,
        "min_plausible_jod": 10.0,
    },
    "power bank": {
        "category": "accessories",
        "subqueries": ["Power Bank", "Anker Power"],
        "required_pattern": r"\b(power\s*bank|powerbank|mah|portable\s*charger)\b",
        "forbidden_pattern": r"\b(case|pouch|cable\s*only)\b",
        "exclude_prebuilt_pc": False,
        "min_plausible_jod": 8.0,
    },
}

ACCESSORY_KEYWORDS = {
    "case", "cover", "sleeve", "bag", "cable", "adapter", "charger",
    "screen protector", "tempered glass", "sticker", "skin", "stand",
    "holder", "mount", "bracket", "riser", "support", "sag",
    "mousepad", "mouse pad", "cleaning", "strap", "band", "pouch",
    "dock", "hub", "thermal paste", "thermal pad", "keycap", "keycaps",
    "earpad", "earpads", "cushion", "replacement", "refill", "empty",
    "box only", "dummy", "screw", "fan grill", "splitter", "extender",
}

PREBUILT_PC_MARKERS = [
    r"\bgaming\s+pc\b",
    r"\bdesktop\s+pc\b",
    r"\bpc\s+build\b",
    r"\bworkstation\b",
    r"\bcustom\s+pc\b",
    r"\bfull\s+pc\b",
    r"\bpc\s+bundle\b",
    r"\ball[- ]in[- ]one\b",
    r"\blaptop\b",
    r"\bnotebook\b",
    r"\bvivobook\b",
    r"\bideapad\b",
    r"\bthinkpad\b",
    r"\bmacbook\b",
    r"\btuf\s+gaming\s+[af]\d",
    r"\brog\s+strix\s+g\d",
    r"\bloq\s+1[56]\b",
    r"\bkatana\b",
    r"\bcyborg\b",
    r"\bvictus\b",
    r"\bomen\b",
    r"\bpredator\s+helios\b",
    r"\bnitro\s+[5v]\b",
]

# Ordered longest/most-specific pattern first for deterministic hardware scoring
GPU_TIERS: list[tuple[str, str, int, str]] = [
    (r"rtx\s*5090", "RTX 5090", 100, "4K Flagship"),
    (r"rtx\s*5080", "RTX 5080", 92, "4K High-Refresh"),
    (r"rtx\s*4090", "RTX 4090", 93, "4K Flagship"),
    (r"rtx\s*5070\s*ti", "RTX 5070 Ti", 86, "1440p/4K Enthusiast"),
    (r"rx\s*9070\s*xt", "RX 9070 XT", 84, "1440p/4K Enthusiast"),
    (r"rtx\s*4080\s*super", "RTX 4080 Super", 87, "4K Ultra"),
    (r"rtx\s*4080", "RTX 4080", 85, "4K Ultra"),
    (r"rx\s*7900\s*xtx", "RX 7900 XTX", 86, "4K High-VRAM"),
    (r"rx\s*7900\s*xt", "RX 7900 XT", 80, "1440p/4K"),
    (r"rtx\s*5070", "RTX 5070", 78, "1440p Sweet Spot"),
    (r"rx\s*9070", "RX 9070", 77, "1440p Sweet Spot"),
    (r"rtx\s*4070\s*ti\s*super", "RTX 4070 Ti Super", 81, "1440p/4K 16GB"),
    (r"rtx\s*4070\s*ti", "RTX 4070 Ti", 77, "1440p High-FPS"),
    (r"rtx\s*4070\s*super", "RTX 4070 Super", 75, "1440p Sweet Spot"),
    (r"rx\s*7900\s*gre", "RX 7900 GRE", 75, "1440p 16GB"),
    (r"rx\s*7800\s*xt", "RX 7800 XT", 73, "1440p 16GB Value"),
    (r"rtx\s*4070", "RTX 4070", 70, "1440p Efficient"),
    (r"rtx\s*5060\s*ti", "RTX 5060 Ti", 68, "1080p/1440p Modern"),
    (r"rx\s*9060\s*xt", "RX 9060 XT", 66, "1080p/1440p Value"),
    (r"rx\s*7700\s*xt", "RX 7700 XT", 66, "1440p Value"),
    (r"rtx\s*4060\s*ti", "RTX 4060 Ti", 62, "1080p Ultra / 1440p"),
    (r"rtx\s*5060", "RTX 5060", 60, "1080p High-FPS"),
    (r"rtx\s*3080\s*ti", "RTX 3080 Ti", 72, "1440p Used/Prev-Gen"),
    (r"rtx\s*3080", "RTX 3080", 68, "1440p Prev-Gen"),
    (r"rtx\s*3070\s*ti", "RTX 3070 Ti", 61, "1440p Prev-Gen"),
    (r"rtx\s*3070", "RTX 3070", 59, "1440p Prev-Gen"),
    (r"arc\s*b580", "Intel Arc B580", 57, "1080p/1440p 12GB Value"),
    (r"rtx\s*4060", "RTX 4060", 55, "1080p Sweet Spot"),
    (r"rx\s*7600\s*xt", "RX 7600 XT", 56, "1080p 16GB"),
    (r"rx\s*7600", "RX 7600", 52, "1080p Value"),
    (r"rtx\s*3060\s*ti", "RTX 3060 Ti", 55, "1080p/1440p"),
    (r"rtx\s*3060", "RTX 3060", 48, "1080p Entry/Mid"),
    (r"rx\s*6750\s*xt", "RX 6750 XT", 60, "1440p 12GB"),
    (r"rx\s*6700\s*xt", "RX 6700 XT", 58, "1440p 12GB"),
    (r"rx\s*6650\s*xt", "RX 6650 XT", 50, "1080p Value"),
    (r"rx\s*6600\s*xt", "RX 6600 XT", 48, "1080p Value"),
    (r"rx\s*6600", "RX 6600", 44, "1080p Budget"),
    (r"rtx\s*3050", "RTX 3050", 35, "1080p Entry"),
    (r"gtx\s*1660\s*super", "GTX 1660 Super", 34, "1080p Budget Legacy"),
    (r"gtx\s*1650", "GTX 1650", 26, "1080p Basic"),
    (r"rx\s*580", "RX 580", 25, "1080p Legacy Budget"),
    (r"gt\s*1030|gt\s*730|gt\s*710", "Display Adapter", 12, "Basic Display Only"),
]

CPU_TIERS: list[tuple[str, str, int]] = [
    (r"9950x3d|9800x3d", "Ryzen X3D Flagship", 98),
    (r"7800x3d|7950x3d", "Ryzen 7000 X3D", 92),
    (r"9950x|9900x|ultra\s*9|14900k|13900k", "Enthusiast Flagship CPU", 90),
    (r"9700x|7900x|7700x|ultra\s*7|14700k|13700k", "High-End CPU", 82),
    (r"9600x|7600x|7600|7500f|ultra\s*5|14600k|13600k", "Mid-Range Sweet Spot CPU", 74),
    (r"5700x3d|5800x3d", "AM4 Gaming King", 75),
    (r"5700x|5800x|14400f|13400f|12600k", "Upper-Budget CPU", 64),
    (r"5600x|5600|12400f|12400", "Budget Gaming Sweet Spot", 56),
    (r"5500|3600|12100f|i3[- ]1[234]", "Entry CPU", 42),
]


@dataclass
class QueryPlan:
    original_query: str
    subqueries: list[str]
    category: str
    is_general_query: bool
    exclude_prebuilt_pc: bool
    min_plausible_jod: float | None = None
    required_pattern: str | None = None
    forbidden_pattern: str | None = None


def build_query_plan(query: str, requested_category: str = "all") -> QueryPlan:
    q_clean = " ".join(query.strip().split())
    q_low = q_clean.lower()

    if q_low in GENERAL_QUERY_EXPANSIONS:
        spec = GENERAL_QUERY_EXPANSIONS[q_low]
        cat = requested_category if requested_category != "all" else spec["category"]
        return QueryPlan(
            original_query=q_clean,
            subqueries=list(spec["subqueries"]),
            category=cat,
            is_general_query=True,
            exclude_prebuilt_pc=bool(spec.get("exclude_prebuilt_pc", False)),
            min_plausible_jod=spec.get("min_plausible_jod"),
            required_pattern=spec.get("required_pattern"),
            forbidden_pattern=spec.get("forbidden_pattern"),
        )

    # Detect single-component queries (e.g. "RTX 4060", "RX 7800 XT", "Ryzen 7 7800X3D")
    is_gpu_specific = bool(re.search(r"\b(rtx|gtx|rx|arc)\s*[a-z]?\d{3,4}", q_low))
    is_cpu_specific = bool(re.search(r"\b(ryzen|core\s*i[3579]|core\s*ultra)\b", q_low))
    wants_system = bool(re.search(r"\b(laptop|pc|build|desktop|notebook|macbook)\b", q_low))

    inferred_cat = requested_category
    if inferred_cat == "all":
        if is_gpu_specific or is_cpu_specific or any(k in q_low for k in ["nvme", "ssd", "ddr5", "ddr4", "motherboard", "psu"]):
            inferred_cat = "pc"
        elif any(k in q_low for k in ["laptop", "macbook", "thinkpad", "vivobook", "ideapad"]):
            inferred_cat = "laptops"
        elif any(k in q_low for k in ["iphone", "galaxy", "pixel", "xiaomi", "redmi", "phone"]):
            inferred_cat = "mobiles"
        elif any(k in q_low for k in ["monitor", "hz", "oled", "ultrawide"]):
            inferred_cat = "monitors"
        elif any(k in q_low for k in ["ps5", "xbox", "switch", "dualsense", "playstation"]):
            inferred_cat = "gaming"

    min_plausible = 75.0 if (is_gpu_specific and not wants_system) else None

    return QueryPlan(
        original_query=q_clean,
        subqueries=[q_clean],
        category=inferred_cat,
        is_general_query=False,
        exclude_prebuilt_pc=(is_gpu_specific or is_cpu_specific) and not wants_system,
        min_plausible_jod=min_plausible,
    )


def extract_specs(title: str) -> dict[str, Any]:
    """Deterministic regex hardware spec extraction — zero AI."""
    low = title.lower()
    tags: list[str] = []
    perf_score = 40.0
    tier_label: str | None = None

    # 1. GPU tier detection
    for pattern, label, score, segment in GPU_TIERS:
        if re.search(pattern, low):
            tier_label = label
            perf_score = max(perf_score, float(score))
            tags.append(label)
            tags.append(segment)
            break

    # 2. VRAM detection (e.g. 16GB, 12GB, 8GB, 24GB GDDR6/GDDR7)
    vram_match = re.search(r"\b(4|6|8|10|12|16|20|24|32)\s*gb\b(?:\s*gddr\d[x]?)?", low)
    if vram_match and (tier_label or "gddr" in low or "vga" in low or "graphics" in low):
        vram = int(vram_match.group(1))
        tags.append(f"{vram}GB VRAM")
        if vram >= 16:
            perf_score += 5.0
        elif vram >= 12:
            perf_score += 3.0
        elif vram <= 6:
            perf_score -= 4.0

    # 3. CPU tier detection
    for pattern, label, score in CPU_TIERS:
        if re.search(pattern, low):
            if not tier_label:
                tier_label = label
            perf_score = max(perf_score, float(score))
            tags.append(label)
            break

    # 4. Storage capacity (TB / GB SSD/NVMe)
    tb_match = re.search(r"\b(\d+(?:\.\d+)?)\s*tb\b", low)
    if tb_match:
        tb = float(tb_match.group(1))
        tags.append(f"{tb:g}TB")
        if any(k in low for k in ["ssd", "nvme", "m.2", "gen4", "gen5"]):
            perf_score = max(perf_score, min(95.0, 50.0 + tb * 18.0))
            if "gen5" in low or "pcie 5" in low:
                tags.append("PCIe Gen5")
                perf_score += 8.0
            elif "gen4" in low or "pcie 4" in low:
                tags.append("PCIe Gen4")
                perf_score += 4.0

    # 5. Monitor specs (Refresh rate + Resolution + Panel)
    hz_match = re.search(r"\b(60|75|100|120|144|165|170|180|200|240|280|300|360)\s*hz\b", low)
    if hz_match:
        hz = int(hz_match.group(1))
        tags.append(f"{hz}Hz")
        perf_score = max(perf_score, 40.0 + min(45.0, hz / 6.0))
    if re.search(r"\b(4k|uhd|3840\s*x\s*2160)\b", low):
        tags.append("4K UHD")
        perf_score += 12.0
    elif re.search(r"\b(2k|qhd|wqhd|1440p|2560\s*x\s*1440)\b", low):
        tags.append("1440p QHD")
        perf_score += 8.0
    elif re.search(r"\b(fhd|1080p|1920\s*x\s*1080)\b", low):
        tags.append("1080p FHD")
    for panel in ["oled", "qd-oled", "mini-led", "ips", "va"]:
        if re.search(rf"\b{panel}\b", low):
            tags.append(panel.upper())
            if "oled" in panel:
                perf_score += 15.0
            elif panel == "ips":
                perf_score += 4.0
            break

    # 6. Power / Battery specs
    mah_match = re.search(r"\b(\d{4,5})\s*mah\b", low)
    if mah_match:
        mah = int(mah_match.group(1))
        tags.append(f"{mah}mAh")
        perf_score = max(perf_score, min(85.0, 35.0 + mah / 500.0))
    watt_match = re.search(r"\b(\d{2,4})\s*w\b", low)
    if watt_match:
        w = int(watt_match.group(1))
        if 15 <= w <= 1600:
            tags.append(f"{w}W")

    # 7. Cooling / Build hints
    if re.search(r"\b(triple\s*fan|3x|gaming\s*oc|tuf|strix|aorus|nitro\+|suprim|proart)\b", low):
        tags.append("Premium Cooler")
        perf_score += 3.0
    elif re.search(r"\b(dual|windforce|ventus|pulse|challenger|eagle)\b", low):
        tags.append("Dual/Standard Cooler")

    # Deduplicate tags preserving order
    dedup_tags = list(dict.fromkeys(tags))[:5]
    return {
        "tier_label": tier_label,
        "perf_score": round(min(perf_score, 105.0), 1),
        "spec_tags": dedup_tags,
    }


def is_prebuilt_or_laptop(title: str) -> bool:
    low = title.lower()
    return any(re.search(pat, low) for pat in PREBUILT_PC_MARKERS)


def is_accessory_listing(title: str, query: str) -> bool:
    q_low = query.lower()
    t_low = title.lower()
    user_wants_accessory = any(ak in q_low for ak in ACCESSORY_KEYWORDS)
    if user_wants_accessory:
        return False
    return any(ak in t_low for ak in ACCESSORY_KEYWORDS)


def score_and_rank_results(
    items: list[dict[str, Any]],
    plan: QueryPlan,
    max_price: float | None = None,
    min_price: float | None = None,
    condition: str = "any",
) -> dict[str, Any]:
    """
    Filter, enrich with deterministic specs + value score, and construct:
      - best_overall
      - best_new
      - best_used
      - alternatives (3 concrete options matching jordan-tech-deals skill)
      - ranked results
    """
    enriched: list[dict[str, Any]] = []
    seen_keys: set[str] = set()

    for raw in items:
        title = raw.get("title", "")
        price = raw.get("price_jod")
        url = raw.get("url", "")
        store_id = raw.get("store_id", "")

        dedup_key = f"{store_id}|{url or title.lower()}"
        if dedup_key in seen_keys:
            continue
        seen_keys.add(dedup_key)

        if condition != "any" and raw.get("condition") != condition:
            continue
        if is_accessory_listing(title, plan.original_query):
            continue
        if plan.exclude_prebuilt_pc and is_prebuilt_or_laptop(title):
            continue
        if plan.required_pattern and not re.search(plan.required_pattern, title, re.I):
            continue
        if plan.forbidden_pattern and re.search(plan.forbidden_pattern, title, re.I):
            continue
        if plan.min_plausible_jod and price is not None and price < plan.min_plausible_jod:
            continue
        if max_price is not None and price is not None and price > max_price:
            continue
        if min_price is not None and price is not None and price < min_price:
            continue

        specs = extract_specs(title)
        perf = specs["perf_score"]
        in_stock = bool(raw.get("in_stock", True))

        # Deterministic Value Score (0..100):
        # Balances hardware tier performance, price efficiency, budget fit, and stock.
        if price is not None and price > 0:
            # Higher perf per sqrt(price) rewards sweet-spot performance-per-JOD
            efficiency = (perf / (price ** 0.55)) * 4.2
            if max_price is not None:
                # Reward utilizing budget well for best performance within budget
                utilization = min(price / max(max_price, 1.0), 1.0)
                budget_fit = (perf * 0.55) + (efficiency * 0.35) + (utilization * 12.0)
            else:
                budget_fit = (perf * 0.45) + (efficiency * 0.55)
            value_score = round(min(99.5, max(10.0, budget_fit)), 1)
        else:
            value_score = round(perf * 0.3, 1)

        if not in_stock:
            value_score = round(value_score * 0.55, 1)

        # Build concise deterministic spec feedback
        pros: list[str] = []
        if specs["spec_tags"]:
            pros.append(" · ".join(specs["spec_tags"][:3]))
        if raw.get("condition") == "used/refurbished":
            pros.append("Used / Open-Box savings")
        if in_stock and price is not None:
            pros.append("In stock")
        elif not in_stock:
            pros.append("Out of stock — verify availability")

        item = {
            **raw,
            "tier_label": specs["tier_label"],
            "perf_score": perf,
            "value_score": value_score,
            "spec_tags": specs["spec_tags"],
            "spec_summary": " | ".join(pros) if pros else "Standard retail listing",
        }
        enriched.append(item)

    # Sort primarily by: priced & in-stock first, then best value_score for general/budget searches
    # or lowest price + relevance for exact-model queries
    if plan.is_general_query or max_price is not None:
        enriched.sort(
            key=lambda x: (
                0 if (x["in_stock"] and x["price_jod"] is not None) else 1,
                -x["value_score"],
                x["price_jod"] if x["price_jod"] is not None else 999999.0,
            )
        )
    else:
        enriched.sort(
            key=lambda x: (
                0 if (x["in_stock"] and x["price_jod"] is not None) else 1,
                0 if x.get("relevance", 0) >= 0.75 else 1,
                x["price_jod"] if x["price_jod"] is not None else 999999.0,
                -x["value_score"],
            )
        )

    priced_in_stock = [x for x in enriched if x["price_jod"] is not None and x["in_stock"]]
    pool = priced_in_stock if priced_in_stock else [x for x in enriched if x["price_jod"] is not None]

    best_overall = pool[0] if pool else (enriched[0] if enriched else None)
    new_items = [x for x in pool if x.get("condition") == "new"]
    used_items = [x for x in pool if x.get("condition") != "new"]

    best_new = min(new_items, key=lambda x: x["price_jod"]) if new_items else None
    best_used = min(used_items, key=lambda x: x["price_jod"]) if used_items else None

    alternatives = _pick_three_alternatives(best_overall, pool)

    return {
        "best_overall": best_overall,
        "best_new": best_new,
        "best_used": best_used,
        "alternatives": alternatives,
        "results": enriched,
    }


def _pick_three_alternatives(
    winner: dict[str, Any] | None,
    pool: list[dict[str, Any]],
) -> list[dict[str, Any]]:
    """
    Follows jordan-tech-deals Step 4:
      1. Alternative 1 — Next-Best Store or Condition Swap
      2. Alternative 2 — Value / Budget Alternative (cheaper JOD)
      3. Alternative 3 — Comparable / Step-Up Alternative (higher spec or rival)
    """
    if not winner or len(pool) < 2:
        return []

    used_urls = {winner["url"]}
    alts: list[dict[str, Any]] = []
    w_price = winner["price_jod"] or 0.0
    w_perf = winner["perf_score"]
    w_store = winner["store_id"]
    w_cond = winner["condition"]

    # Alt 1: Different store (or opposite condition) closest in tier/price
    alt1_candidates = [
        x for x in pool
        if x["url"] not in used_urls and (x["store_id"] != w_store or x["condition"] != w_cond)
    ]
    if alt1_candidates:
        alt1 = min(
            alt1_candidates,
            key=lambda x: (
                0 if x["condition"] != w_cond else 1,
                abs((x["price_jod"] or w_price) - w_price),
            ),
        )
        used_urls.add(alt1["url"])
        reason = (
            f"Condition swap ({alt1['condition']}) at {alt1['store']}"
            if alt1["condition"] != w_cond
            else f"Next-best store option at {alt1['store']}"
        )
        alts.append({
            "slot": "Alternative 1",
            "kind": "Next-Best Store / Condition Swap",
            "reason": reason,
            "product": alt1,
        })

    # Alt 2: Budget / Value Alternative (strictly cheaper than winner)
    cheaper = [
        x for x in pool
        if x["url"] not in used_urls and x["price_jod"] is not None and x["price_jod"] < w_price * 0.96
    ]
    if cheaper:
        alt2 = max(cheaper, key=lambda x: x["value_score"])
        used_urls.add(alt2["url"])
        savings = round(w_price - alt2["price_jod"], 2)
        alts.append({
            "slot": "Alternative 2",
            "kind": "Budget / Value Pick",
            "reason": f"Saves {savings:.0f} JOD while keeping strong value score ({alt2['value_score']})",
            "product": alt2,
        })

    # Alt 3: Step-Up / Comparable Rival
    step_up = [
        x for x in pool
        if x["url"] not in used_urls and (
            x["perf_score"] > w_perf
            or (x["tier_label"] and x["tier_label"] != winner.get("tier_label"))
        )
    ]
    if step_up:
        alt3 = max(step_up, key=lambda x: (x["perf_score"], x["value_score"]))
        used_urls.add(alt3["url"])
        diff = round((alt3["price_jod"] or w_price) - w_price, 2)
        diff_str = f"+{diff:.0f} JOD step-up" if diff > 0 else f"{abs(diff):.0f} JOD less"
        alts.append({
            "slot": "Alternative 3",
            "kind": "Step-Up / Rival Option",
            "reason": f"{alt3.get('tier_label') or 'Comparable rival'} ({diff_str}) at {alt3['store']}",
            "product": alt3,
        })

    # Backfill up to 3 alternatives from remaining top results if needed
    remaining = [x for x in pool if x["url"] not in used_urls]
    while len(alts) < 3 and remaining:
        nxt = remaining.pop(0)
        used_urls.add(nxt["url"])
        idx = len(alts) + 1
        alts.append({
            "slot": f"Alternative {idx}",
            "kind": "Additional Verified Option",
            "reason": f"Available at {nxt['store']} for {nxt['price_jod']:.2f} JOD",
            "product": nxt,
        })

    return alts
