import 'dart:async';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/deal_models.dart';
import 'jordan_scraper.dart';

const Map<String, int> validCadences = {
  'hourly': 3600,
  '6h': 21600,
  'daily': 86400,
  'weekly': 604800,
  'manual': 0,
};

/// 100% On-Device Persistence & Auto-Refresh Scheduler (zero backend required!)
class LocalDealStore {
  static const _kCadence = 'dp_cadence';
  static const _kAutoRefresh = 'dp_auto_refresh';
  static const _kLastRefresh = 'dp_last_refresh';
  static const _kLastSummary = 'dp_last_summary';
  static const _kWatchlist = 'dp_watchlist';
  static const _kDeals = 'dp_daily_deals';
  static const _kTemu = 'dp_temu_vetted';

  SharedPreferences? _prefs;
  bool _initialized = false;
  bool _isRefreshing = false;
  Timer? _timer;

  bool get isRefreshing => _isRefreshing;

  Future<void> init() async {
    if (_initialized) return;
    _prefs = await SharedPreferences.getInstance();
    _initialized = true;

    if (!_prefs!.containsKey(_kCadence)) {
      await _prefs!.setString(_kCadence, 'hourly');
    }
    if (!_prefs!.containsKey(_kAutoRefresh)) {
      await _prefs!.setBool(_kAutoRefresh, true);
    }
    if (!_prefs!.containsKey(_kWatchlist)) {
      await _saveWatchlistJson([
        {'id': 1, 'query': 'GPU', 'category': 'pc', 'max_price_jod': 450.0, 'jordan_enabled': true, 'temu_enabled': true},
        {'id': 2, 'query': 'Gaming Monitor', 'category': 'monitors', 'max_price_jod': 220.0, 'jordan_enabled': true, 'temu_enabled': false},
        {'id': 3, 'query': 'SSD', 'category': 'pc', 'max_price_jod': 90.0, 'jordan_enabled': true, 'temu_enabled': true},
        {'id': 4, 'query': 'Gaming Laptop', 'category': 'laptops', 'max_price_jod': 750.0, 'jordan_enabled': true, 'temu_enabled': false},
        {'id': 5, 'query': 'Power Bank', 'category': 'accessories', 'max_price_jod': 40.0, 'jordan_enabled': true, 'temu_enabled': true},
      ]);
    }

    _scheduleNextTick();
  }

  String _todayStr() {
    final now = DateTime.now().toUtc();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  SchedulerConfig getSchedulerConfig() {
    final cadence = _prefs?.getString(_kCadence) ?? 'hourly';
    final interval = validCadences[cadence] ?? 3600;
    final enabled = (_prefs?.getBool(_kAutoRefresh) ?? true) && interval > 0;
    final lastStr = _prefs?.getString(_kLastRefresh);
    String? nextStr;

    if (enabled && interval > 0) {
      final base = (lastStr != null && lastStr.isNotEmpty)
          ? (DateTime.tryParse(lastStr) ?? DateTime.now().toUtc())
          : DateTime.now().toUtc();
      nextStr = base.add(Duration(seconds: interval)).toIso8601String();
    }

    return SchedulerConfig(
      cadence: cadence,
      intervalSeconds: interval,
      autoRefreshEnabled: enabled,
      jordanDefault: true,
      temuDefault: true,
      lastRefreshAt: lastStr,
      nextRefreshAt: nextStr,
      lastRefreshSummary: _prefs?.getString(_kLastSummary) ?? 'On-device live tracker ready',
      isRefreshing: _isRefreshing,
    );
  }

  Future<SchedulerConfig> updateScheduler({
    String? cadence,
    bool? autoRefreshEnabled,
  }) async {
    await init();
    if (cadence != null && validCadences.containsKey(cadence)) {
      await _prefs?.setString(_kCadence, cadence);
    }
    if (autoRefreshEnabled != null) {
      await _prefs?.setBool(_kAutoRefresh, autoRefreshEnabled);
    }
    _scheduleNextTick();
    return getSchedulerConfig();
  }

  void _scheduleNextTick() {
    _timer?.cancel();
    final cfg = getSchedulerConfig();
    if (!cfg.autoRefreshEnabled || cfg.intervalSeconds <= 0) return;

    Duration wait = Duration(seconds: cfg.intervalSeconds);
    if (cfg.lastRefreshAt != null) {
      final last = DateTime.tryParse(cfg.lastRefreshAt!);
      if (last != null) {
        final elapsed = DateTime.now().toUtc().difference(last);
        if (elapsed.inSeconds >= cfg.intervalSeconds) {
          wait = const Duration(seconds: 2);
        } else {
          wait = Duration(seconds: cfg.intervalSeconds - elapsed.inSeconds);
        }
      }
    } else {
      wait = const Duration(seconds: 2);
    }

    _timer = Timer(wait, () async {
      await runSweepNow(reason: 'scheduled');
      _scheduleNextTick();
    });
  }

  // --- Watchlist ---
  List<Map<String, dynamic>> _readWatchlistRaw() {
    final s = _prefs?.getString(_kWatchlist);
    if (s == null || s.isEmpty) return [];
    final decoded = jsonDecode(s) as List<dynamic>;
    return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> _saveWatchlistJson(List<Map<String, dynamic>> list) async {
    await _prefs?.setString(_kWatchlist, jsonEncode(list));
  }

  List<WatchlistItem> getWatchlist() =>
      _readWatchlistRaw().map(WatchlistItem.fromJson).toList();

  Future<WatchlistItem> addWatchlist({
    required String query,
    String category = 'all',
    double? maxPriceJod,
    bool jordanEnabled = true,
    bool temuEnabled = true,
  }) async {
    final list = _readWatchlistRaw();
    final nextId = list.isEmpty
        ? 1
        : list.map((e) => (e['id'] as num).toInt()).reduce((a, b) => a > b ? a : b) + 1;
    final entry = <String, dynamic>{
      'id': nextId,
      'query': query.trim(),
      'category': category,
      'max_price_jod': maxPriceJod,
      'jordan_enabled': jordanEnabled,
      'temu_enabled': temuEnabled,
      'last_checked_at': null,
    };
    list.add(entry);
    await _saveWatchlistJson(list);
    return WatchlistItem.fromJson(entry);
  }

  Future<void> deleteWatchlist(int id) async {
    final list = _readWatchlistRaw()..removeWhere((e) => (e['id'] as num).toInt() == id);
    await _saveWatchlistJson(list);
  }

  // --- Today's Deals & Price Drops ---
  Map<String, Map<String, dynamic>> _readDealsMap() {
    final s = _prefs?.getString(_kDeals);
    if (s == null || s.isEmpty) return {};
    final decoded = jsonDecode(s) as Map<String, dynamic>;
    return decoded.map((k, v) => MapEntry(k, Map<String, dynamic>.from(v as Map)));
  }

  Future<void> _saveDealsMap(Map<String, Map<String, dynamic>> map) async {
    await _prefs?.setString(_kDeals, jsonEncode(map));
  }

  Future<Map<String, dynamic>> runSweepNow({String reason = 'manual'}) async {
    if (_isRefreshing) return {'status': 'already_running'};
    _isRefreshing = true;

    int updated = 0;
    int drops = 0;
    int newToday = 0;
    final today = _todayStr();
    final nowIso = DateTime.now().toUtc().toIso8601String();

    try {
      final watchlist = getWatchlist();
      final dealsMap = _readDealsMap();

      for (final w in watchlist) {
        if (!w.jordanEnabled) continue;
        try {
          final res = await searchJordanStoresOnDevice(
            query: w.query,
            category: w.category,
            maxPrice: w.maxPriceJod,
            limit: 12,
          );
          for (final item in res.results) {
            if (item.priceJod == null || !item.inStock) continue;
            final key = '${item.storeId}|${item.url}';
            final existing = dealsMap[key];
            double? prevPrice;
            double delta = 0.0;
            String firstSeen = today;

            if (existing != null) {
              firstSeen = (existing['first_seen_date'] ?? today).toString();
              final oldP = (existing['price_jod'] as num?)?.toDouble();
              if (oldP != null && (item.priceJod! - oldP).abs() >= 0.01) {
                prevPrice = oldP;
                delta = double.parse((item.priceJod! - oldP).toStringAsFixed(2));
                if (delta < 0) drops++;
              } else {
                prevPrice = (existing['previous_price_jod'] as num?)?.toDouble();
                delta = prevPrice != null
                    ? double.parse((item.priceJod! - prevPrice).toStringAsFixed(2))
                    : 0.0;
              }
            } else {
              newToday++;
            }

            dealsMap[key] = {
              'source': 'jordan',
              'watch_query': w.query,
              'category': res.category,
              'title': item.title,
              'price_jod': item.priceJod,
              'previous_price_jod': prevPrice,
              'price_delta_jod': delta,
              'price_raw': item.priceRaw,
              'store': item.store,
              'store_id': item.storeId,
              'store_area': item.storeArea,
              'shop_address': item.shopAddress,
              'shop_phone': item.shopPhone,
              'condition': item.condition,
              'in_stock': item.inStock,
              'url': item.url,
              'value_score': item.valueScore,
              'perf_score': item.perfScore,
              'tier_label': item.tierLabel,
              'spec_tags': item.specTags,
              'spec_summary': item.specSummary,
              'first_seen_date': firstSeen,
              'last_seen_date': today,
              'updated_at': nowIso,
            };
            updated++;
          }
        } catch (_) {}
      }

      // Keep top 120 freshest highest-value deals so local storage stays tiny
      if (dealsMap.length > 120) {
        final entries = dealsMap.entries.toList()
          ..sort((a, b) =>
              ((b.value['value_score'] as num?) ?? 0).compareTo((a.value['value_score'] as num?) ?? 0));
        dealsMap
          ..clear()
          ..addEntries(entries.take(120));
      }

      await _saveDealsMap(dealsMap);
      await _prefs?.setString(_kLastRefresh, nowIso);
      final summary = '$updated live deals updated ($drops drops, $newToday new today)';
      await _prefs?.setString(_kLastSummary, summary);
      return {'status': 'completed', 'updated': updated, 'drops': drops, 'new_today': newToday};
    } finally {
      _isRefreshing = false;
    }
  }

  List<DealProduct> getTodayDeals({
    String category = 'all',
    String filterMode = 'all',
    double? maxPrice,
  }) {
    final today = _todayStr();
    final map = _readDealsMap();
    final out = <DealProduct>[];

    for (final raw in map.values) {
      final isNewToday = raw['first_seen_date'] == today;
      final delta = (raw['price_delta_jod'] as num?)?.toDouble() ?? 0.0;
      final cond = (raw['condition'] ?? 'new').toString();
      final cat = (raw['category'] ?? 'all').toString();
      final price = (raw['price_jod'] as num?)?.toDouble();

      if (category != 'all' && cat != category) continue;
      if (filterMode == 'drops' && delta >= 0) continue;
      if (filterMode == 'new_today' && !isNewToday) continue;
      if (filterMode == 'used' && cond == 'new') continue;
      if (maxPrice != null && price != null && price > maxPrice) continue;

      String? badge;
      if (delta < 0) {
        badge = 'Dropped ${delta.abs().toStringAsFixed(0)} JOD';
      } else if (isNewToday) {
        badge = 'New Today';
      } else if (((raw['value_score'] as num?) ?? 0) >= 75) {
        badge = 'Top Value';
      }

      out.add(DealProduct.fromJson({
        ...raw,
        'is_new_today': isNewToday,
        'is_price_drop': delta < 0,
        'deal_badge': badge,
      }));
    }

    out.sort((a, b) {
      final dA = a.isPriceDrop ? 0 : 1;
      final dB = b.isPriceDrop ? 0 : 1;
      if (dA != dB) return dA.compareTo(dB);
      final v = b.valueScore.compareTo(a.valueScore);
      if (v != 0) return v;
      return (a.priceJod ?? 999999).compareTo(b.priceJod ?? 999999);
    });

    return out;
  }

  // --- Saved Vetted Temu Board ---
  List<Map<String, dynamic>> _readTemuRaw() {
    final s = _prefs?.getString(_kTemu);
    if (s == null || s.isEmpty) return [];
    final decoded = jsonDecode(s) as List<dynamic>;
    return decoded.map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  Future<void> _saveTemuRaw(List<Map<String, dynamic>> list) async {
    await _prefs?.setString(_kTemu, jsonEncode(list));
  }

  List<TemuVettedItem> getTemuVetted({String? query}) {
    final items = _readTemuRaw().map(TemuVettedItem.fromJson).toList();
    if (query == null || query.trim().isEmpty) return items;
    final tokens = query.toLowerCase().split(RegExp(r'\s+')).where((t) => t.length > 1).toList();
    return items.where((i) => tokens.any(i.title.toLowerCase().contains)).toList();
  }

  Future<TemuVettedItem> saveTemuVetted(TemuVettedItem item) async {
    final list = _readTemuRaw();
    final nextId = list.isEmpty
        ? 1
        : list.map((e) => (e['id'] as num).toInt()).reduce((a, b) => a > b ? a : b) + 1;
    final map = <String, dynamic>{
      'id': nextId,
      'title': item.title,
      'url': item.url,
      'grid_price_jod': item.gridPriceJod,
      'real_sku_price_jod': item.realSkuPriceJod,
      'price_jump_pct': item.priceJumpPct,
      'pack_count': item.packCount,
      'unit_price_jod': item.unitPriceJod,
      'rating': item.rating,
      'sold_count': item.soldCount,
      'estimated_landed_jod': item.estimatedLandedJod,
      'verdict': item.verdict,
      'verdict_reason': item.verdictReason,
      'risk_flags': item.riskFlags,
      'spec_tags': item.specTags,
      'manual_checks': item.manualChecks,
      'value_score': item.valueScore,
      'local_jordan_best_jod': item.localJordanBestJod,
      'local_jordan_store': item.localJordanStore,
      'local_savings_jod': item.localSavingsJod,
      if (item.landedCost != null)
        'landed_cost': {
          'base_price_jod': item.landedCost!.basePriceJod,
          'estimated_tax_jod': item.landedCost!.estimatedTaxJod,
          'estimated_landed_jod': item.landedCost!.estimatedLandedJod,
          'duties_bundled': item.landedCost!.dutiesBundled,
          'exceeds_200_jod_limit': item.landedCost!.exceeds200JodLimit,
          'below_min_checkout': item.landedCost!.belowMinCheckout,
          'notes': item.landedCost!.notes,
        },
    };
    list.insert(0, map);
    if (list.length > 60) list.removeRange(60, list.length);
    await _saveTemuRaw(list);
    return TemuVettedItem.fromJson(map);
  }

  Future<void> deleteTemuVetted(int id) async {
    final list = _readTemuRaw()..removeWhere((e) => (e['id'] as num).toInt() == id);
    await _saveTemuRaw(list);
  }
}
