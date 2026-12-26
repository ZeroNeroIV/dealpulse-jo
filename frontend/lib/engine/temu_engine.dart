import 'dart:math' as math;

import '../models/deal_models.dart';
import 'spec_engine.dart';

const double usdToJod = 0.709;
const double jordanCifLimitJod = 200.0;
const double jordanGstRate = 0.16;
const double jordanMinParcelFeeJod = 5.0;
const double temuMinCheckoutJod = 15.0;

final List<(RegExp, String)> _baitPatterns = [
  (
    RegExp(r'\b(empty\s*case|case\s*only|shell\s*only|box\s*only|cover\s*only)\b',
        caseSensitive: false),
    'Possible bait: case/shell only',
  ),
  (
    RegExp(r'\b(refill|replacement\s*(tip|pad|strap|cable|head)|spare\s*part)\b',
        caseSensitive: false),
    'Possible bait: refill or spare part',
  ),
  (
    RegExp(r'\b(1\s*pc\b|single\s*piece|only\s*1\b)\b', caseSensitive: false),
    'Check pack count: single piece listing',
  ),
  (
    RegExp(r'\b(dummy|replica|display\s*model|prop|toy\s*model)\b', caseSensitive: false),
    'High risk: dummy/replica item',
  ),
  (
    RegExp(r'\b(sticker|decal|skin\s*only|dust\s*plug)\b', caseSensitive: false),
    'Possible bait: accessory sticker/plug',
  ),
  (
    RegExp(r'\b(bracket|mount|stand|holder|riser\s*cable)\b', caseSensitive: false),
    'Accessory item — verify not teaser for main hardware',
  ),
];

final List<RegExp> _highRiskHardware = [
  RegExp(r'\b(rtx|gtx|radeon|rx\s*\d{3,4}|gpu|graphics\s*card)\b', caseSensitive: false),
  RegExp(r'\b(iphone|macbook|playstation|ps5|xbox|nintendo\s*switch)\b', caseSensitive: false),
  RegExp(r'\b(ssd|nvme|microsd|flash\s*drive|usb\s*\d+tb)\b', caseSensitive: false),
  RegExp(r'\b(cpu|ryzen|core\s*i[3579]|motherboard|psu|power\s*supply)\b', caseSensitive: false),
];

({String topSelling, String priceLowToHigh}) buildTemuSearchUrls(String query) {
  final q = Uri.encodeQueryComponent(query.trim());
  return (
    topSelling: 'https://www.temu.com/search_result.html?search_key=$q',
    priceLowToHigh: 'https://www.temu.com/search_result.html?search_key=$q&sort_type=2',
  );
}

String sanitizeTemuUrl(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return '';
  final uri = Uri.tryParse(trimmed);
  if (uri == null || !uri.host.toLowerCase().contains('temu.com')) return trimmed;
  const keep = {'goods_id', 'search_key', 'sort_type', 'spec_id', 'sku_id'};
  final filtered = Map<String, String>.fromEntries(
    uri.queryParameters.entries.where((e) => keep.contains(e.key)),
  );
  return uri.replace(queryParameters: filtered.isEmpty ? null : filtered).toString();
}

int extractPackCount(String title, [int? explicitCount]) {
  if (explicitCount != null && explicitCount >= 1) return explicitCount;
  final low = title.toLowerCase();
  final patterns = [
    RegExp(r'\b(\d{1,3})[\s-]*(?:pcs?|pieces?|pack|packs|pk|pairs?|sets?|units?|rolls?|sheets?|count|ct)\b'),
    RegExp(r'\bpack[\s-]*of[\s-]*(\d{1,3})\b'),
    RegExp(r'\bset[\s-]*of[\s-]*(\d{1,3})\b'),
    RegExp(r'\b(\d{1,2})[\s-]*x\s*(?!\d)'),
  ];
  for (final p in patterns) {
    final m = p.firstMatch(low);
    if (m != null) {
      final v = int.tryParse(m.group(1)!) ?? 1;
      if (v >= 1 && v <= 500) return v;
    }
  }
  return 1;
}

double toJod(double price, String currency) {
  final cur = currency.trim().toUpperCase();
  final val = cur == 'USD' ? price * usdToJod : price;
  return double.parse(val.toStringAsFixed(2));
}

LandedCost computeJordanLandedCost(double priceJod, {bool dutiesBundled = false}) {
  final notes = <String>[];
  if (priceJod < temuMinCheckoutJod) {
    notes.add(
      'Below Temu minimum checkout (~${temuMinCheckoutJod.toInt()} JOD) — filler items could inflate spend.',
    );
  }

  late final double estTax;
  late final double landed;
  if (dutiesBundled) {
    estTax = 0.0;
    landed = double.parse(priceJod.toStringAsFixed(2));
    notes.add('Taxes marked bundled at checkout — verify on final Temu checkout screen.');
  } else if (priceJod <= jordanCifLimitJod) {
    estTax = double.parse(
        math.max(jordanMinParcelFeeJod, priceJod * jordanGstRate).toStringAsFixed(2));
    landed = double.parse((priceJod + estTax).toStringAsFixed(2));
    notes.add(
      'Jordan Feb 2026 rule (<=200 JOD CIF): 0% customs + 16% GST (min 5 JOD) -> +${estTax.toStringAsFixed(2)} JOD.',
    );
  } else {
    estTax = double.parse((priceJod * 0.25).toStringAsFixed(2));
    landed = double.parse((priceJod + estTax).toStringAsFixed(2));
    notes.add('Exceeds 200 JOD CIF threshold — full Jordan customs + 16% GST apply.');
  }

  return LandedCost(
    basePriceJod: double.parse(priceJod.toStringAsFixed(2)),
    estimatedTaxJod: estTax,
    estimatedLandedJod: landed,
    dutiesBundled: dutiesBundled,
    exceeds200JodLimit: priceJod > jordanCifLimitJod,
    belowMinCheckout: priceJod < temuMinCheckoutJod,
    notes: notes,
  );
}

TemuVettedItem vetTemuItem({
  required String title,
  required double shownPrice,
  double? realSkuPrice,
  String currency = 'JOD',
  int? packCount,
  double? rating,
  int? soldCount,
  String url = '',
  bool dutiesBundled = false,
  double? budgetJod,
  double? localJordanBestJod,
  String? localJordanStore,
  int? id,
}) {
  final effective = (realSkuPrice != null && realSkuPrice > 0) ? realSkuPrice : shownPrice;
  final gridJod = toJod(shownPrice, currency);
  final realJod = toJod(effective, currency);
  final units = extractPackCount(title, packCount);
  final unitJod = double.parse((realJod / math.max(units, 1)).toStringAsFixed(3));

  final flags = <String>[];
  int risk = 0;

  for (final b in _baitPatterns) {
    if (b.$1.hasMatch(title)) {
      flags.add(b.$2);
      risk += 22;
    }
  }

  double jumpPct = 0.0;
  if (realSkuPrice != null && shownPrice > 0 && realSkuPrice > shownPrice * 1.15) {
    jumpPct = double.parse((((realSkuPrice - shownPrice) / shownPrice) * 100).toStringAsFixed(1));
    flags.add('Teaser jump +${jumpPct.round()}% (${gridJod.toStringAsFixed(1)} -> ${realJod.toStringAsFixed(1)} JOD)');
    risk += jumpPct >= 35 ? 28 : 15;
  }

  final isMajorHw = _highRiskHardware.any((r) => r.hasMatch(title));
  if (isMajorHw) {
    flags.add('Major PC/phone/storage hardware: high fake-spec & zero local warranty risk');
    risk += 30;
  }

  if (rating == null) {
    flags.add('Rating not verified');
    risk += 12;
  } else if (rating < 4.2) {
    flags.add('Low rating (${rating.toStringAsFixed(1)}/5)');
    risk += 25;
  }

  if (soldCount != null && soldCount < 20) {
    flags.add('Low sold count ($soldCount sold)');
    risk += 10;
  }

  final landed = computeJordanLandedCost(realJod, dutiesBundled: dutiesBundled);
  final specs = extractSpecs(title);

  final overBudget = budgetJod != null && landed.estimatedLandedJod > budgetJod;
  if (overBudget) {
    flags.add('Over budget after landed cost (${landed.estimatedLandedJod.toStringAsFixed(1)} JOD)');
    risk += 20;
  }

  final double? localDelta = (localJordanBestJod != null && localJordanBestJod > 0)
      ? double.parse((localJordanBestJod - landed.estimatedLandedJod).toStringAsFixed(2))
      : null;

  late final String verdict;
  late final String reason;
  if (risk >= 55 || overBudget) {
    verdict = 'Skip';
    reason = 'High bait/fake-spec risk or over budget after Jordan landed cost.';
  } else if (isMajorHw) {
    verdict = 'Compare Locally';
    reason = 'Core hardware is safer in Amman/Irbid with local warranty.';
  } else if (localDelta != null) {
    if (localDelta <= 4.0) {
      verdict = 'Compare Locally';
      reason =
          'Local price (${localJordanBestJod!.toStringAsFixed(0)} JOD at ${localJordanStore ?? "JO"}) is within 4 JOD — local pickup wins.';
    } else if (risk >= 25) {
      verdict = 'Compare Locally';
      reason = 'Moderate risk flags — verify real SKU photos and local stores.';
    } else {
      verdict = 'Buy';
      reason =
          'Clean check — saves ~${localDelta.toStringAsFixed(1)} JOD vs local (${localJordanBestJod!.toStringAsFixed(0)} JOD).';
    }
  } else if (risk >= 25 || landed.exceeds200JodLimit) {
    verdict = 'Compare Locally';
    reason = 'Verify SKU specs, photo reviews, and local pricing before buying.';
  } else {
    verdict = 'Buy';
    reason = 'Clean deterministic check with strong unit value.';
  }

  final valueScore = double.parse(
    math
        .max(5.0, math.min(99.0, 68.0 + (rating ?? 4.3) * 8.0 - risk * 0.7 - math.min(35.0, landed.estimatedLandedJod * 0.15) * 0.3))
        .toStringAsFixed(1),
  );

  return TemuVettedItem(
    id: id,
    title: title.trim(),
    url: sanitizeTemuUrl(url),
    gridPriceJod: gridJod,
    realSkuPriceJod: realJod,
    priceJumpPct: jumpPct,
    packCount: units,
    unitPriceJod: unitJod,
    rating: rating,
    soldCount: soldCount,
    estimatedLandedJod: landed.estimatedLandedJod,
    landedCost: landed,
    verdict: verdict,
    verdictReason: reason,
    riskFlags: flags,
    specTags: specs.specTags,
    manualChecks: const [
      'Open the winning link in the Temu mobile app to check app-only coupons/credit offers.',
      'Confirm the selected SKU swatch & pack count on the final cart screen.',
      'Watch Temu\'s 30-day price adjustment window after ordering.',
    ],
    valueScore: valueScore,
    localJordanBestJod: localJordanBestJod,
    localJordanStore: localJordanStore,
    localSavingsJod: localDelta,
  );
}

List<TemuVettedItem> parsePastedTemuText(
  String rawText, {
  String defaultCurrency = 'JOD',
  double? budgetJod,
  double? localJordanBestJod,
  String? localJordanStore,
}) {
  final results = <TemuVettedItem>[];
  for (final rawLine in rawText.split('\n')) {
    final ln = rawLine.trim();
    if (ln.isEmpty) continue;

    if (ln.contains('|')) {
      final parts = ln.split('|').map((p) => p.trim()).toList();
      final title = parts.first;
      final pMatch = RegExp(r'(\d+(?:\.\d{1,3})?)').firstMatch(parts.length > 1 ? parts[1] : '');
      if (pMatch == null || title.length < 3) continue;
      final price = double.parse(pMatch.group(1)!);
      final cur = (ln.contains('\$') || ln.toLowerCase().contains('usd')) ? 'USD' : defaultCurrency;
      double? rating;
      int? sold;
      String url = '';
      for (final p in parts.skip(2)) {
        if (p.startsWith('http')) {
          url = p;
        } else if (RegExp(r'\bsold\b', caseSensitive: false).hasMatch(p)) {
          sold = _parseSold(p);
        } else if (RegExp(r'^[0-5](?:\.\d)?$').hasMatch(p)) {
          rating = double.tryParse(p);
        }
      }
      results.add(vetTemuItem(
        title: title,
        shownPrice: price,
        realSkuPrice: price,
        currency: cur,
        rating: rating,
        soldCount: sold,
        url: url,
        budgetJod: budgetJod,
        localJordanBestJod: localJordanBestJod,
        localJordanStore: localJordanStore,
      ));
      continue;
    }

    final pm = RegExp(
      r'(?:JOD|JD|\$|USD)\s*(\d+(?:\.\d{1,2})?)|(\d+(?:\.\d{1,2})?)\s*(?:JOD|JD|د\.أ)',
      caseSensitive: false,
    ).firstMatch(ln);
    if (pm != null) {
      final price = double.parse((pm.group(1) ?? pm.group(2))!);
      final cur = (ln.contains('\$') || ln.toLowerCase().contains('usd')) ? 'USD' : defaultCurrency;
      final urlM = RegExp(r'https?://\S+').firstMatch(ln);
      final url = urlM?.group(0) ?? '';
      var title = ln.replaceAll(RegExp(r'https?://\S+'), '');
      title = title
          .replaceAll(
            RegExp(
              r'(?:JOD|JD|\$|USD)\s*\d+(?:\.\d{1,2})?|\d+(?:\.\d{1,2})?\s*(?:JOD|JD|د\.أ)',
              caseSensitive: false,
            ),
            '',
          )
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      if (title.length >= 4) {
        results.add(vetTemuItem(
          title: title,
          shownPrice: price,
          realSkuPrice: price,
          currency: cur,
          soldCount: _parseSold(ln),
          url: url,
          budgetJod: budgetJod,
          localJordanBestJod: localJordanBestJod,
          localJordanStore: localJordanStore,
        ));
      }
    }
  }

  results.sort((a, b) => b.valueScore.compareTo(a.valueScore));
  return results;
}

int? _parseSold(String text) {
  final m = RegExp(r'(\d+(?:\.\d+)?)\s*(k)?\+?\s*sold', caseSensitive: false).firstMatch(text);
  if (m == null) return null;
  var v = double.parse(m.group(1)!);
  if (m.group(2) != null) v *= 1000;
  return v.round();
}

TemuSearchResult buildTemuSearchResult({
  required String query,
  required List<TemuVettedItem> savedVetted,
  double? budgetJod,
  double? localJordanBestJod,
  String? localJordanStore,
}) {
  final urls = buildTemuSearchUrls(query);
  final tokens = query
      .toLowerCase()
      .split(RegExp(r'\s+'))
      .where((t) => t.length > 1)
      .toList();

  final matched = <TemuVettedItem>[];
  for (final item in savedVetted) {
    final hay = item.title.toLowerCase();
    if (tokens.isEmpty || tokens.any(hay.contains)) {
      final re = vetTemuItem(
        id: item.id,
        title: item.title,
        shownPrice: item.gridPriceJod,
        realSkuPrice: item.realSkuPriceJod,
        currency: 'JOD',
        packCount: item.packCount,
        rating: item.rating,
        soldCount: item.soldCount,
        url: item.url,
        dutiesBundled: item.landedCost?.dutiesBundled ?? false,
        budgetJod: budgetJod,
        localJordanBestJod: localJordanBestJod,
        localJordanStore: localJordanStore,
      );
      if (budgetJod == null || re.estimatedLandedJod <= budgetJod) {
        matched.add(re);
      }
    }
  }
  matched.sort((a, b) => b.valueScore.compareTo(a.valueScore));

  return TemuSearchResult(
    query: query,
    status: matched.isNotEmpty ? 'vetted_and_ready' : 'signed_in_session_required',
    gatePolicy: 'Zero-bypass compliant',
    advisory:
        'Open Temu directly in your browser or app for live signed-in prices, then paste any listing in Temu Vet to catch bait SKUs and compute Jordan landed cost.',
    topSellingUrl: urls.topSelling,
    priceLowUrl: urls.priceLowToHigh,
    vettedCount: matched.length,
    bestPick: matched.isNotEmpty ? matched.first : null,
    results: matched,
  );
}
