import 'package:flutter_test/flutter_test.dart';
import 'package:dealpulse_jo/engine/jordan_scraper.dart';
import 'package:dealpulse_jo/engine/spec_engine.dart';
import 'package:dealpulse_jo/engine/temu_engine.dart';

void main() {
  test('parses Jordanian JOD price formats accurately', () {
    expect(parseJodPrice('JOD 1,099 . 00'), 1099.0);
    expect(parseJodPrice('769,00 JOD'), 769.0);
    expect(parseJodPrice('8,000 د.ا', decimalComma3: true), 8.0);
    expect(parseJodPrice('33JOD'), 33.0);
    expect(parseJodPrice('649.00 JOD Ex Tax: 550.00 JOD'), 649.0);
  });

  test('general GPU query filters accessories & prebuilt PCs and picks 3 alternatives', () {
    final plan = buildQueryPlan('GPU');
    expect(plan.isGeneralQuery, isTrue);
    expect(plan.excludePrebuiltPc, isTrue);

    final raw = [
      const RawProduct(
        title: 'ASUS Dual GeForce RTX 4060 8GB OC',
        priceJod: 265.0,
        priceRaw: '265 JOD',
        store: 'City Center',
        storeId: 'citycenter',
        storeArea: 'Gardens',
        shopAddress: '',
        shopPhone: '',
        condition: 'new',
        inStock: true,
        url: 'https://citycenter.jo/rtx4060',
        imageUrl: null,
        relevance: 1.0,
      ),
      const RawProduct(
        title: 'Sapphire Pulse RX 7700 XT 12GB Gaming',
        priceJod: 389.0,
        priceRaw: '389 JOD',
        store: 'Taipei Computer',
        storeId: 'taipei',
        storeArea: 'Gardens',
        shopAddress: '',
        shopPhone: '',
        condition: 'new',
        inStock: true,
        url: 'https://taipeicomputer.jo/rx7700xt',
        imageUrl: null,
        relevance: 1.0,
      ),
      const RawProduct(
        title: 'Vertical GPU Holder Bracket RGB',
        priceJod: 18.0,
        priceRaw: '18 JOD',
        store: 'PC Circle',
        storeId: 'pccircle',
        storeArea: 'Sports City',
        shopAddress: '',
        shopPhone: '',
        condition: 'new',
        inStock: true,
        url: 'https://pccircle.com/gpu-holder',
        imageUrl: null,
        relevance: 1.0,
      ),
      const RawProduct(
        title: 'Gaming PC RTX 4060 Ryzen 5 5600',
        priceJod: 650.0,
        priceRaw: '650 JOD',
        store: 'CompuMe',
        storeId: 'compume',
        storeArea: 'Gardens',
        shopAddress: '',
        shopPhone: '',
        condition: 'new',
        inStock: true,
        url: 'https://compume.jo/pc-4060',
        imageUrl: null,
        relevance: 1.0,
      ),
      const RawProduct(
        title: 'Gigabyte RTX 4060 Eagle 8GB Open Box',
        priceJod: 225.0,
        priceRaw: '225 JOD',
        store: 'PC Yard',
        storeId: 'pcyard',
        storeArea: 'Amman',
        shopAddress: '',
        shopPhone: '',
        condition: 'used/refurbished',
        inStock: true,
        url: 'https://store.pcyard.net/rtx4060-used',
        imageUrl: null,
        relevance: 1.0,
      ),
    ];

    final ranked = scoreAndRankResults(raw, plan: plan, maxPrice: 450.0);
    final urls = ranked.results.map((r) => r.url).toSet();
    expect(urls.contains('https://pccircle.com/gpu-holder'), isFalse);
    expect(urls.contains('https://compume.jo/pc-4060'), isFalse);
    expect(ranked.bestOverall, isNotNull);
    expect(ranked.bestUsed?.storeId, 'pcyard');
    expect(ranked.alternatives.length, greaterThanOrEqualTo(2));
  });

  test('Temu engine detects bait variants, pack unit price, and Jordan Feb 2026 landed cost', () {
    expect(extractPackCount('USB-C Braided Cable 3-Pack 100W'), 3);

    final lcSmall = computeJordanLandedCost(20.0);
    expect(lcSmall.estimatedTaxJod, 5.0);
    expect(lcSmall.estimatedLandedJod, 25.0);

    final lcMid = computeJordanLandedCost(100.0);
    expect(lcMid.estimatedTaxJod, 16.0);
    expect(lcMid.estimatedLandedJod, 116.0);

    final bait = vetTemuItem(
      title: '65W GaN Charger Empty Case Only',
      shownPrice: 4.0,
      realSkuPrice: 12.0,
      rating: 4.0,
      soldCount: 10,
    );
    expect(bait.verdict, 'Skip');
    expect(bait.riskFlags.any((f) => f.toLowerCase().contains('case/shell')), isTrue);

    final parsed = parsePastedTemuText(
      'UGREEN 100W USB-C Cable 2-Pack | 6.50 JOD | 4.8 | 3.2K+ sold | https://www.temu.com/goods.html?goods_id=123',
    );
    expect(parsed.length, 1);
    expect(parsed.first.packCount, 2);
    expect(parsed.first.unitPriceJod, 3.25);
  });
}
