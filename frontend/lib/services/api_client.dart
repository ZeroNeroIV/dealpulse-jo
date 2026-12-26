import '../engine/jordan_scraper.dart';
import '../engine/local_store.dart';
import '../engine/temu_engine.dart';
import '../models/deal_models.dart';

/// 100% Pure-Dart On-Device Deal Engine (zero external backend required).
class ApiClient {
  final LocalDealStore _store = LocalDealStore();

  Future<void> init() async {
    await _store.init();
  }

  Future<UnifiedSearchResponse> search({
    required String query,
    double? budgetJod,
    String category = 'all',
    String condition = 'any',
    required bool jordan,
    required bool temu,
  }) async {
    if (!jordan && !temu) {
      throw Exception('Turn on Jordan Tech or Temu first.');
    }

    JordanSearchResult? jordanData;
    if (jordan) {
      jordanData = await searchJordanStoresOnDevice(
        query: query,
        category: category,
        maxPrice: budgetJod,
        condition: condition,
        limit: 35,
      );
    }

    TemuSearchResult? temuData;
    if (temu) {
      final saved = _store.getTemuVetted(query: query);
      temuData = buildTemuSearchResult(
        query: query,
        savedVetted: saved,
        budgetJod: budgetJod,
        localJordanBestJod: jordanData?.bestOverall?.priceJod,
        localJordanStore: jordanData?.bestOverall?.store,
      );
    }

    return UnifiedSearchResponse(
      query: query.trim(),
      budgetJod: budgetJod,
      jordanEnabled: jordan,
      temuEnabled: temu,
      jordan: jordanData,
      temu: temuData,
    );
  }

  Future<({SchedulerConfig scheduler, List<DealProduct> deals, List<TemuVettedItem> temu})>
      getTodayDeals({
    String category = 'all',
    String filterMode = 'all',
    double? maxPrice,
  }) async {
    return (
      scheduler: _store.getSchedulerConfig(),
      deals: _store.getTodayDeals(
        category: category,
        filterMode: filterMode,
        maxPrice: maxPrice,
      ),
      temu: _store.getTemuVetted(),
    );
  }

  Future<SchedulerConfig> getScheduler() async => _store.getSchedulerConfig();

  Future<SchedulerConfig> updateScheduler({
    String? cadence,
    bool? autoRefreshEnabled,
  }) async {
    return _store.updateScheduler(
      cadence: cadence,
      autoRefreshEnabled: autoRefreshEnabled,
    );
  }

  Future<Map<String, dynamic>> triggerRefresh({bool wait = false}) async {
    if (wait) {
      return _store.runSweepNow(reason: 'manual');
    }
    if (_store.isRefreshing) return {'status': 'already_running'};
    _store.runSweepNow(reason: 'manual');
    return {'status': 'started'};
  }

  Future<List<WatchlistItem>> getWatchlist() async => _store.getWatchlist();

  Future<WatchlistItem> addWatchlist({
    required String query,
    String category = 'all',
    double? maxPriceJod,
    bool jordanEnabled = true,
    bool temuEnabled = true,
  }) async {
    return _store.addWatchlist(
      query: query,
      category: category,
      maxPriceJod: maxPriceJod,
      jordanEnabled: jordanEnabled,
      temuEnabled: temuEnabled,
    );
  }

  Future<void> deleteWatchlist(int id) async => _store.deleteWatchlist(id);

  Future<({TemuVettedItem vetted, DealProduct? localMatch})> vetTemuListing({
    required String title,
    required double shownPrice,
    double? realSkuPrice,
    String currency = 'JOD',
    int? packCount,
    double? rating,
    int? soldCount,
    String url = '',
    String queryTag = '',
    bool dutiesBundled = false,
    double? budgetJod,
    bool compareLocalJordan = true,
    bool saveToBoard = true,
  }) async {
    double? localBest;
    String? localStore;
    DealProduct? localMatch;

    if (compareLocalJordan) {
      final lookup = queryTag.trim().isNotEmpty
          ? queryTag.trim()
          : title.trim().split(RegExp(r'\s+')).take(4).join(' ');
      if (lookup.length >= 2) {
        try {
          final jres = await searchJordanStoresOnDevice(
            query: lookup,
            maxPrice: budgetJod,
            limit: 5,
          );
          if (jres.bestOverall?.priceJod != null) {
            localBest = jres.bestOverall!.priceJod;
            localStore = jres.bestOverall!.store;
            localMatch = jres.bestOverall;
          }
        } catch (_) {}
      }
    }

    final vetted = vetTemuItem(
      title: title,
      shownPrice: shownPrice,
      realSkuPrice: realSkuPrice,
      currency: currency,
      packCount: packCount,
      rating: rating,
      soldCount: soldCount,
      url: url,
      dutiesBundled: dutiesBundled,
      budgetJod: budgetJod,
      localJordanBestJod: localBest,
      localJordanStore: localStore,
    );

    final saved = saveToBoard ? await _store.saveTemuVetted(vetted) : vetted;
    return (vetted: saved, localMatch: localMatch);
  }

  Future<List<TemuVettedItem>> parseTemuPaste({
    required String rawText,
    String queryTag = '',
    String currency = 'JOD',
    double? budgetJod,
    bool compareLocalJordan = true,
    bool saveToBoard = true,
  }) async {
    double? localBest;
    String? localStore;

    if (compareLocalJordan && queryTag.trim().isNotEmpty) {
      try {
        final jres = await searchJordanStoresOnDevice(
          query: queryTag.trim(),
          maxPrice: budgetJod,
          limit: 5,
        );
        localBest = jres.bestOverall?.priceJod;
        localStore = jres.bestOverall?.store;
      } catch (_) {}
    }

    final parsed = parsePastedTemuText(
      rawText,
      defaultCurrency: currency,
      budgetJod: budgetJod,
      localJordanBestJod: localBest,
      localJordanStore: localStore,
    );

    if (!saveToBoard) return parsed;
    final out = <TemuVettedItem>[];
    for (final item in parsed) {
      out.add(await _store.saveTemuVetted(item));
    }
    return out;
  }

  Future<List<TemuVettedItem>> getTemuVetted({String? query}) async =>
      _store.getTemuVetted(query: query);

  Future<void> deleteTemuVetted(int id) async => _store.deleteTemuVetted(id);

  Future<({List<LocalShop> shops, List<String> areas, List<String> categories})> getShops({
    String? query,
    String? area,
    String? category,
  }) async {
    final all = await loadBundledShops();
    final areas = all.map((s) => s.area).where((a) => a.isNotEmpty).toSet().toList()..sort();
    final categories =
        all.map((s) => s.category).where((c) => c.isNotEmpty).toSet().toList()..sort();

    var filtered = all;
    if (area != null && area != 'All') {
      filtered =
          filtered.where((s) => s.area.toLowerCase().contains(area.toLowerCase())).toList();
    }
    if (category != null && category != 'All') {
      filtered = filtered
          .where((s) => s.category.toLowerCase().contains(category.toLowerCase()))
          .toList();
    }
    if (query != null && query.trim().isNotEmpty) {
      final ql = query.trim().toLowerCase();
      filtered = filtered
          .where((s) =>
              s.shop.toLowerCase().contains(ql) ||
              s.whatTheySell.toLowerCase().contains(ql) ||
              s.address.toLowerCase().contains(ql) ||
              s.area.toLowerCase().contains(ql))
          .toList();
    }

    return (shops: filtered, areas: areas, categories: categories);
  }
}
