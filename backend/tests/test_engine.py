"""Deterministic unit tests for DealPulse JO (Zero-AI scraper, spec engine, Temu vetter, DB)."""

from __future__ import annotations

from app.jordan_scraper import parse_jod_price
from app.spec_engine import build_query_plan, extract_specs, score_and_rank_results
from app.temu_engine import (
    compute_jordan_landed_cost,
    extract_pack_count,
    parse_pasted_temu_text,
    vet_temu_item,
)


def test_parse_jod_price_formats():
    assert parse_jod_price("JOD 1,099 . 00") == 1099.0
    assert parse_jod_price("769,00 JOD") == 769.0
    assert parse_jod_price("8,000 د.ا", decimal_comma_3=True) == 8.0
    assert parse_jod_price("33JOD") == 33.0
    assert parse_jod_price("649.00 JOD Ex Tax: 550.00 JOD") == 649.0


def test_general_gpu_expansion_and_scoring():
    plan = build_query_plan("GPU")
    assert plan.is_general_query is True
    assert plan.exclude_prebuilt_pc is True
    assert "RTX" in plan.subqueries

    sample = [
        {
            "title": "ASUS Dual GeForce RTX 4060 8GB OC",
            "price_jod": 265.0,
            "store": "City Center",
            "store_id": "citycenter",
            "condition": "new",
            "in_stock": True,
            "url": "https://citycenter.jo/rtx4060",
            "relevance": 1.0,
        },
        {
            "title": "Sapphire Pulse RX 7700 XT 12GB Gaming",
            "price_jod": 389.0,
            "store": "Taipei Computer",
            "store_id": "taipei",
            "condition": "new",
            "in_stock": True,
            "url": "https://taipeicomputer.jo/rx7700xt",
            "relevance": 1.0,
        },
        {
            "title": "Vertical GPU Holder Bracket RGB",
            "price_jod": 18.0,
            "store": "PC Circle",
            "store_id": "pccircle",
            "condition": "new",
            "in_stock": True,
            "url": "https://pccircle.com/gpu-holder",
            "relevance": 1.0,
        },
        {
            "title": "Gaming PC RTX 4060 Ryzen 5 5600 16GB",
            "price_jod": 650.0,
            "store": "CompuMe",
            "store_id": "compume",
            "condition": "new",
            "in_stock": True,
            "url": "https://compume.jo/pc-4060",
            "relevance": 1.0,
        },
        {
            "title": "Gigabyte RTX 4060 Eagle 8GB Open Box",
            "price_jod": 225.0,
            "store": "PC Yard",
            "store_id": "pcyard",
            "condition": "used/refurbished",
            "in_stock": True,
            "url": "https://store.pcyard.net/rtx4060-used",
            "relevance": 1.0,
        },
        {
            "title": "MSI RTX 5070 12GB Ventus 3X",
            "price_jod": 540.0,
            "store": "GTS Jordan",
            "store_id": "gts",
            "condition": "new",
            "in_stock": True,
            "url": "https://gts.jo/rtx5070",
            "relevance": 1.0,
        },
    ]

    ranked = score_and_rank_results(sample, plan=plan, max_price=450.0)
    # Bracket, prebuilt PC, and over-budget 5070 must all be filtered out
    urls = {r["url"] for r in ranked["results"]}
    assert "https://pccircle.com/gpu-holder" not in urls
    assert "https://compume.jo/pc-4060" not in urls
    assert "https://gts.jo/rtx5070" not in urls
    assert ranked["best_overall"] is not None
    assert ranked["best_used"]["store_id"] == "pcyard"
    assert len(ranked["alternatives"]) >= 2


def test_temu_vetting_and_jordan_landed_cost():
    assert extract_pack_count("USB-C Braided Cable 3-Pack 100W") == 3

    # <= 200 JOD CIF minimum 5 JOD parcel fee check
    lc_small = compute_jordan_landed_cost(20.0, duties_bundled=False)
    assert lc_small["estimated_tax_jod"] == 5.0
    assert lc_small["estimated_landed_jod"] == 25.0

    # <= 200 JOD CIF 16% GST > 5 JOD
    lc_mid = compute_jordan_landed_cost(100.0, duties_bundled=False)
    assert lc_mid["estimated_tax_jod"] == 16.0
    assert lc_mid["estimated_landed_jod"] == 116.0

    # Bait teaser jump detection
    vetted = vet_temu_item(
        title="Anker Style 65W GaN Charger Empty Case Only",
        shown_price=4.0,
        real_sku_price=12.0,
        currency="JOD",
        rating=4.0,
        sold_count=10,
    )
    assert vetted["verdict"] == "Skip"
    assert any("case/shell only" in f.lower() for f in vetted["risk_flags"])
    assert any("teaser price jump" in f.lower() for f in vetted["risk_flags"])

    # Paste parser
    parsed = parse_pasted_temu_text(
        "UGREEN 100W USB-C Cable 2-Pack | 6.50 JOD | 4.8 | 3.2K+ sold | https://www.temu.com/goods.html?goods_id=12345"
    )
    assert len(parsed) == 1
    assert parsed[0]["pack_count"] == 2
    assert parsed[0]["unit_price_jod"] == 3.25


if __name__ == "__main__":
    test_parse_jod_price_formats()
    test_general_gpu_expansion_and_scoring()
    test_temu_vetting_and_jordan_landed_cost()
    print("ALL_UNIT_TESTS_PASSED")
