class DealProduct {
  final String source;
  final String title;
  final double? priceJod;
  final String priceRaw;
  final String store;
  final String storeId;
  final String storeArea;
  final String shopAddress;
  final String shopPhone;
  final String condition;
  final bool inStock;
  final String url;
  final String? imageUrl;
  final double valueScore;
  final double perfScore;
  final String? tierLabel;
  final List<String> specTags;
  final String specSummary;
  final double? previousPriceJod;
  final double priceDeltaJod;
  final bool isNewToday;
  final bool isPriceDrop;
  final String? dealBadge;
  final String? watchQuery;
  final String? updatedAt;

  const DealProduct({
    required this.source,
    required this.title,
    required this.priceJod,
    required this.priceRaw,
    required this.store,
    required this.storeId,
    required this.storeArea,
    required this.shopAddress,
    required this.shopPhone,
    required this.condition,
    required this.inStock,
    required this.url,
    required this.imageUrl,
    required this.valueScore,
    required this.perfScore,
    required this.tierLabel,
    required this.specTags,
    required this.specSummary,
    this.previousPriceJod,
    this.priceDeltaJod = 0,
    this.isNewToday = false,
    this.isPriceDrop = false,
    this.dealBadge,
    this.watchQuery,
    this.updatedAt,
  });

  factory DealProduct.fromJson(Map<String, dynamic> j) {
    return DealProduct(
      source: (j['source'] ?? 'jordan').toString(),
      title: (j['title'] ?? '').toString(),
      priceJod: j['price_jod'] == null ? null : (j['price_jod'] as num).toDouble(),
      priceRaw: (j['price_raw'] ?? '').toString(),
      store: (j['store'] ?? '').toString(),
      storeId: (j['store_id'] ?? '').toString(),
      storeArea: (j['store_area'] ?? '').toString(),
      shopAddress: (j['shop_address'] ?? '').toString(),
      shopPhone: (j['shop_phone'] ?? '').toString(),
      condition: (j['condition'] ?? 'new').toString(),
      inStock: j['in_stock'] != false,
      url: (j['url'] ?? '').toString(),
      imageUrl: j['image_url']?.toString(),
      valueScore: j['value_score'] == null ? 0 : (j['value_score'] as num).toDouble(),
      perfScore: j['perf_score'] == null ? 0 : (j['perf_score'] as num).toDouble(),
      tierLabel: j['tier_label']?.toString(),
      specTags: (j['spec_tags'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      specSummary: (j['spec_summary'] ?? '').toString(),
      previousPriceJod:
          j['previous_price_jod'] == null ? null : (j['previous_price_jod'] as num).toDouble(),
      priceDeltaJod:
          j['price_delta_jod'] == null ? 0 : (j['price_delta_jod'] as num).toDouble(),
      isNewToday: j['is_new_today'] == true,
      isPriceDrop: j['is_price_drop'] == true,
      dealBadge: j['deal_badge']?.toString(),
      watchQuery: j['watch_query']?.toString(),
      updatedAt: j['updated_at']?.toString(),
    );
  }
}

class DealAlternative {
  final String slot;
  final String kind;
  final String reason;
  final DealProduct product;

  const DealAlternative({
    required this.slot,
    required this.kind,
    required this.reason,
    required this.product,
  });

  factory DealAlternative.fromJson(Map<String, dynamic> j) {
    return DealAlternative(
      slot: (j['slot'] ?? '').toString(),
      kind: (j['kind'] ?? '').toString(),
      reason: (j['reason'] ?? '').toString(),
      product: DealProduct.fromJson(j['product'] as Map<String, dynamic>),
    );
  }
}

class JordanSearchResult {
  final String query;
  final List<String> expandedSubqueries;
  final bool isGeneralQuery;
  final String category;
  final int storesQueried;
  final int storesSucceeded;
  final int totalMatches;
  final DealProduct? bestOverall;
  final DealProduct? bestNew;
  final DealProduct? bestUsed;
  final List<DealAlternative> alternatives;
  final List<DealProduct> results;

  const JordanSearchResult({
    required this.query,
    required this.expandedSubqueries,
    required this.isGeneralQuery,
    required this.category,
    required this.storesQueried,
    required this.storesSucceeded,
    required this.totalMatches,
    required this.bestOverall,
    required this.bestNew,
    required this.bestUsed,
    required this.alternatives,
    required this.results,
  });

  factory JordanSearchResult.fromJson(Map<String, dynamic> j) {
    return JordanSearchResult(
      query: (j['query'] ?? '').toString(),
      expandedSubqueries:
          (j['expanded_subqueries'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      isGeneralQuery: j['is_general_query'] == true,
      category: (j['category'] ?? 'all').toString(),
      storesQueried: (j['stores_queried'] as num? ?? 0).toInt(),
      storesSucceeded: (j['stores_succeeded'] as num? ?? 0).toInt(),
      totalMatches: (j['total_matches'] as num? ?? 0).toInt(),
      bestOverall: j['best_overall'] == null
          ? null
          : DealProduct.fromJson(j['best_overall'] as Map<String, dynamic>),
      bestNew: j['best_new'] == null
          ? null
          : DealProduct.fromJson(j['best_new'] as Map<String, dynamic>),
      bestUsed: j['best_used'] == null
          ? null
          : DealProduct.fromJson(j['best_used'] as Map<String, dynamic>),
      alternatives: (j['alternatives'] as List<dynamic>? ?? [])
          .map((e) => DealAlternative.fromJson(e as Map<String, dynamic>))
          .toList(),
      results: (j['results'] as List<dynamic>? ?? [])
          .map((e) => DealProduct.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class LandedCost {
  final double basePriceJod;
  final double estimatedTaxJod;
  final double estimatedLandedJod;
  final bool dutiesBundled;
  final bool exceeds200JodLimit;
  final bool belowMinCheckout;
  final List<String> notes;

  const LandedCost({
    required this.basePriceJod,
    required this.estimatedTaxJod,
    required this.estimatedLandedJod,
    required this.dutiesBundled,
    required this.exceeds200JodLimit,
    required this.belowMinCheckout,
    required this.notes,
  });

  factory LandedCost.fromJson(Map<String, dynamic> j) {
    return LandedCost(
      basePriceJod: (j['base_price_jod'] as num? ?? 0).toDouble(),
      estimatedTaxJod: (j['estimated_tax_jod'] as num? ?? 0).toDouble(),
      estimatedLandedJod: (j['estimated_landed_jod'] as num? ?? 0).toDouble(),
      dutiesBundled: j['duties_bundled'] == true,
      exceeds200JodLimit: j['exceeds_200_jod_limit'] == true,
      belowMinCheckout: j['below_min_checkout'] == true,
      notes: (j['notes'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
    );
  }
}

class TemuVettedItem {
  final int? id;
  final String title;
  final String url;
  final double gridPriceJod;
  final double realSkuPriceJod;
  final double priceJumpPct;
  final int packCount;
  final double unitPriceJod;
  final double? rating;
  final int? soldCount;
  final double estimatedLandedJod;
  final LandedCost? landedCost;
  final String verdict;
  final String verdictReason;
  final List<String> riskFlags;
  final List<String> specTags;
  final List<String> manualChecks;
  final double valueScore;
  final double? localJordanBestJod;
  final String? localJordanStore;
  final double? localSavingsJod;

  const TemuVettedItem({
    required this.id,
    required this.title,
    required this.url,
    required this.gridPriceJod,
    required this.realSkuPriceJod,
    required this.priceJumpPct,
    required this.packCount,
    required this.unitPriceJod,
    required this.rating,
    required this.soldCount,
    required this.estimatedLandedJod,
    required this.landedCost,
    required this.verdict,
    required this.verdictReason,
    required this.riskFlags,
    required this.specTags,
    required this.manualChecks,
    required this.valueScore,
    required this.localJordanBestJod,
    required this.localJordanStore,
    required this.localSavingsJod,
  });

  factory TemuVettedItem.fromJson(Map<String, dynamic> j) {
    final lc = j['landed_cost'] is Map<String, dynamic>
        ? LandedCost.fromJson(j['landed_cost'] as Map<String, dynamic>)
        : null;
    return TemuVettedItem(
      id: j['id'] == null ? null : (j['id'] as num).toInt(),
      title: (j['title'] ?? '').toString(),
      url: (j['url'] ?? '').toString(),
      gridPriceJod: (j['grid_price_jod'] as num? ?? 0).toDouble(),
      realSkuPriceJod: (j['real_sku_price_jod'] as num? ?? 0).toDouble(),
      priceJumpPct: (j['price_jump_pct'] as num? ?? 0).toDouble(),
      packCount: (j['pack_count'] as num? ?? 1).toInt(),
      unitPriceJod: (j['unit_price_jod'] as num? ?? 0).toDouble(),
      rating: j['rating'] == null ? null : (j['rating'] as num).toDouble(),
      soldCount: j['sold_count'] == null ? null : (j['sold_count'] as num).toInt(),
      estimatedLandedJod: lc?.estimatedLandedJod ??
          (j['estimated_landed_jod'] as num? ?? 0).toDouble(),
      landedCost: lc,
      verdict: (j['verdict'] ?? 'Compare Locally').toString(),
      verdictReason: (j['verdict_reason'] ?? '').toString(),
      riskFlags: (j['risk_flags'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      specTags: (j['spec_tags'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      manualChecks: (j['manual_checks'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      valueScore: (j['value_score'] as num? ?? 0).toDouble(),
      localJordanBestJod: j['local_jordan_best_jod'] == null
          ? null
          : (j['local_jordan_best_jod'] as num).toDouble(),
      localJordanStore: j['local_jordan_store']?.toString(),
      localSavingsJod: j['local_savings_jod'] == null
          ? null
          : (j['local_savings_jod'] as num).toDouble(),
    );
  }
}

class TemuSearchResult {
  final String query;
  final String status;
  final String gatePolicy;
  final String advisory;
  final String topSellingUrl;
  final String priceLowUrl;
  final int vettedCount;
  final TemuVettedItem? bestPick;
  final List<TemuVettedItem> results;

  const TemuSearchResult({
    required this.query,
    required this.status,
    required this.gatePolicy,
    required this.advisory,
    required this.topSellingUrl,
    required this.priceLowUrl,
    required this.vettedCount,
    required this.bestPick,
    required this.results,
  });

  factory TemuSearchResult.fromJson(Map<String, dynamic> j) {
    final urls = j['search_urls'] as Map<String, dynamic>? ?? {};
    return TemuSearchResult(
      query: (j['query'] ?? '').toString(),
      status: (j['status'] ?? '').toString(),
      gatePolicy: (j['gate_policy'] ?? '').toString(),
      advisory: (j['advisory'] ?? '').toString(),
      topSellingUrl: (urls['top_selling'] ?? '').toString(),
      priceLowUrl: (urls['price_low_to_high'] ?? '').toString(),
      vettedCount: (j['vetted_count'] as num? ?? 0).toInt(),
      bestPick: j['best_temu_pick'] == null
          ? null
          : TemuVettedItem.fromJson(j['best_temu_pick'] as Map<String, dynamic>),
      results: (j['results'] as List<dynamic>? ?? [])
          .map((e) => TemuVettedItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class UnifiedSearchResponse {
  final String query;
  final double? budgetJod;
  final bool jordanEnabled;
  final bool temuEnabled;
  final JordanSearchResult? jordan;
  final TemuSearchResult? temu;

  const UnifiedSearchResponse({
    required this.query,
    required this.budgetJod,
    required this.jordanEnabled,
    required this.temuEnabled,
    required this.jordan,
    required this.temu,
  });

  factory UnifiedSearchResponse.fromJson(Map<String, dynamic> j) {
    final sw = j['switches'] as Map<String, dynamic>? ?? {};
    return UnifiedSearchResponse(
      query: (j['query'] ?? '').toString(),
      budgetJod: j['budget_jod'] == null ? null : (j['budget_jod'] as num).toDouble(),
      jordanEnabled: sw['jordan'] != false,
      temuEnabled: sw['temu'] != false,
      jordan: j['jordan'] == null
          ? null
          : JordanSearchResult.fromJson(j['jordan'] as Map<String, dynamic>),
      temu: j['temu'] == null
          ? null
          : TemuSearchResult.fromJson(j['temu'] as Map<String, dynamic>),
    );
  }
}

class SchedulerConfig {
  final String cadence;
  final int intervalSeconds;
  final bool autoRefreshEnabled;
  final bool jordanDefault;
  final bool temuDefault;
  final String? lastRefreshAt;
  final String? nextRefreshAt;
  final String lastRefreshSummary;
  final bool isRefreshing;

  const SchedulerConfig({
    required this.cadence,
    required this.intervalSeconds,
    required this.autoRefreshEnabled,
    required this.jordanDefault,
    required this.temuDefault,
    required this.lastRefreshAt,
    required this.nextRefreshAt,
    required this.lastRefreshSummary,
    required this.isRefreshing,
  });

  factory SchedulerConfig.fromJson(Map<String, dynamic> j) {
    return SchedulerConfig(
      cadence: (j['cadence'] ?? 'hourly').toString(),
      intervalSeconds: (j['interval_seconds'] as num? ?? 3600).toInt(),
      autoRefreshEnabled: j['auto_refresh_enabled'] != false,
      jordanDefault: j['jordan_default'] != false,
      temuDefault: j['temu_default'] != false,
      lastRefreshAt: j['last_refresh_at']?.toString(),
      nextRefreshAt: j['next_refresh_at']?.toString(),
      lastRefreshSummary: (j['last_refresh_summary'] ?? '').toString(),
      isRefreshing: j['is_refreshing'] == true,
    );
  }
}

class WatchlistItem {
  final int id;
  final String query;
  final String category;
  final double? maxPriceJod;
  final bool jordanEnabled;
  final bool temuEnabled;
  final String? lastCheckedAt;

  const WatchlistItem({
    required this.id,
    required this.query,
    required this.category,
    required this.maxPriceJod,
    required this.jordanEnabled,
    required this.temuEnabled,
    required this.lastCheckedAt,
  });

  factory WatchlistItem.fromJson(Map<String, dynamic> j) {
    return WatchlistItem(
      id: (j['id'] as num).toInt(),
      query: (j['query'] ?? '').toString(),
      category: (j['category'] ?? 'all').toString(),
      maxPriceJod: j['max_price_jod'] == null ? null : (j['max_price_jod'] as num).toDouble(),
      jordanEnabled: j['jordan_enabled'] != false,
      temuEnabled: j['temu_enabled'] != false,
      lastCheckedAt: j['last_checked_at']?.toString(),
    );
  }
}

class LocalShop {
  final String shop;
  final String category;
  final String area;
  final String whatTheySell;
  final String address;
  final String phone;
  final String website;

  const LocalShop({
    required this.shop,
    required this.category,
    required this.area,
    required this.whatTheySell,
    required this.address,
    required this.phone,
    required this.website,
  });

  factory LocalShop.fromJson(Map<String, dynamic> j) {
    return LocalShop(
      shop: (j['shop'] ?? '').toString(),
      category: (j['category'] ?? '').toString(),
      area: (j['area'] ?? '').toString(),
      whatTheySell: (j['what_they_sell'] ?? '').toString(),
      address: (j['address'] ?? '').toString(),
      phone: (j['phone'] ?? '').toString(),
      website: (j['website'] ?? '').toString(),
    );
  }
}
