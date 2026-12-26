import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../models/deal_models.dart';

const String _envBaseUrl = String.fromEnvironment('API_BASE_URL', defaultValue: '');

class ApiClient {
  static const String _prefKeyBaseUrl = 'dealpulse_api_base_url';
  String _baseUrl = '';

  String get baseUrl => _baseUrl;

  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefKeyBaseUrl);
    if (saved != null && saved.trim().isNotEmpty) {
      _baseUrl = _cleanUrl(saved);
      return;
    }
    if (_envBaseUrl.isNotEmpty) {
      _baseUrl = _cleanUrl(_envBaseUrl);
      return;
    }
    if (kIsWeb) {
      // When served by FastAPI on the same host, use same origin;
      // on static GitHub Pages (*.github.io), default to local backend until configured in Settings.
      final origin = Uri.base.origin;
      if (origin.startsWith('http') && !Uri.base.host.endsWith('github.io')) {
        _baseUrl = _cleanUrl(origin);
        return;
      }
    }
    _baseUrl = 'http://localhost:8000';
  }

  Future<void> setBaseUrl(String url) async {
    _baseUrl = _cleanUrl(url);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefKeyBaseUrl, _baseUrl);
  }

  String _cleanUrl(String u) {
    final trimmed = u.trim();
    return trimmed.endsWith('/') ? trimmed.substring(0, trimmed.length - 1) : trimmed;
  }

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = Uri.parse(_baseUrl);
    return base.replace(
      path: path,
      queryParameters: (query == null || query.isEmpty) ? null : query,
    );
  }

  Future<Map<String, dynamic>> _decodeResponse(http.Response resp) async {
    final body = utf8.decode(resp.bodyBytes);
    final decoded = jsonDecode(body);
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      final msg = decoded is Map && decoded['detail'] != null
          ? decoded['detail'].toString()
          : 'HTTP ${resp.statusCode}';
      throw Exception(msg);
    }
    return decoded as Map<String, dynamic>;
  }

  Future<UnifiedSearchResponse> search({
    required String query,
    double? budgetJod,
    String category = 'all',
    String condition = 'any',
    required bool jordan,
    required bool temu,
  }) async {
    final params = <String, String>{
      'q': query.trim(),
      'category': category,
      'condition': condition,
      'jordan': jordan.toString(),
      'temu': temu.toString(),
    };
    if (budgetJod != null && budgetJod > 0) {
      params['budget'] = budgetJod.toStringAsFixed(2);
    }
    final resp = await http
        .get(_uri('/api/search', params))
        .timeout(const Duration(seconds: 45));
    return UnifiedSearchResponse.fromJson(await _decodeResponse(resp));
  }

  Future<({SchedulerConfig scheduler, List<DealProduct> deals, List<TemuVettedItem> temu})>
      getTodayDeals({
    String category = 'all',
    String filterMode = 'all',
    double? maxPrice,
  }) async {
    final params = <String, String>{
      'category': category,
      'filter_mode': filterMode,
    };
    if (maxPrice != null && maxPrice > 0) {
      params['max_price'] = maxPrice.toStringAsFixed(2);
    }
    final resp = await http
        .get(_uri('/api/deals/today', params))
        .timeout(const Duration(seconds: 20));
    final data = await _decodeResponse(resp);
    return (
      scheduler: SchedulerConfig.fromJson(data['scheduler'] as Map<String, dynamic>),
      deals: (data['deals'] as List<dynamic>? ?? [])
          .map((e) => DealProduct.fromJson(e as Map<String, dynamic>))
          .toList(),
      temu: (data['temu_vetted'] as List<dynamic>? ?? [])
          .map((e) => TemuVettedItem.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<SchedulerConfig> getScheduler() async {
    final resp = await http.get(_uri('/api/scheduler')).timeout(const Duration(seconds: 12));
    return SchedulerConfig.fromJson(await _decodeResponse(resp));
  }

  Future<SchedulerConfig> updateScheduler({
    String? cadence,
    bool? autoRefreshEnabled,
    bool? jordanDefault,
    bool? temuDefault,
  }) async {
    final payload = <String, dynamic>{};
    if (cadence != null) payload['cadence'] = cadence;
    if (autoRefreshEnabled != null) payload['auto_refresh_enabled'] = autoRefreshEnabled;
    if (jordanDefault != null) payload['jordan_default'] = jordanDefault;
    if (temuDefault != null) payload['temu_default'] = temuDefault;

    final resp = await http
        .patch(
          _uri('/api/scheduler'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(const Duration(seconds: 12));
    return SchedulerConfig.fromJson(await _decodeResponse(resp));
  }

  Future<Map<String, dynamic>> triggerRefresh({bool wait = false}) async {
    final resp = await http
        .post(_uri('/api/refresh', {'wait': wait.toString()}))
        .timeout(Duration(seconds: wait ? 90 : 15));
    return _decodeResponse(resp);
  }

  Future<List<WatchlistItem>> getWatchlist() async {
    final resp = await http.get(_uri('/api/watchlist')).timeout(const Duration(seconds: 12));
    final data = await _decodeResponse(resp);
    return (data['items'] as List<dynamic>? ?? [])
        .map((e) => WatchlistItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<WatchlistItem> addWatchlist({
    required String query,
    String category = 'all',
    double? maxPriceJod,
    bool jordanEnabled = true,
    bool temuEnabled = true,
  }) async {
    final resp = await http
        .post(
          _uri('/api/watchlist'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'query': query.trim(),
            'category': category,
            'max_price_jod': maxPriceJod,
            'jordan_enabled': jordanEnabled,
            'temu_enabled': temuEnabled,
          }),
        )
        .timeout(const Duration(seconds: 12));
    return WatchlistItem.fromJson(await _decodeResponse(resp));
  }

  Future<void> deleteWatchlist(int id) async {
    final resp =
        await http.delete(_uri('/api/watchlist/$id')).timeout(const Duration(seconds: 12));
    await _decodeResponse(resp);
  }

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
    final resp = await http
        .post(
          _uri('/api/temu/vet'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'query_tag': queryTag,
            'title': title,
            'shown_price': shownPrice,
            'real_sku_price': realSkuPrice,
            'currency': currency,
            'pack_count': packCount,
            'rating': rating,
            'sold_count': soldCount,
            'url': url,
            'duties_bundled': dutiesBundled,
            'budget_jod': budgetJod,
            'compare_local_jordan': compareLocalJordan,
            'save_to_board': saveToBoard,
          }),
        )
        .timeout(const Duration(seconds: 35));
    final data = await _decodeResponse(resp);
    return (
      vetted: TemuVettedItem.fromJson(data['vetted'] as Map<String, dynamic>),
      localMatch: data['local_match'] == null
          ? null
          : DealProduct.fromJson(data['local_match'] as Map<String, dynamic>),
    );
  }

  Future<List<TemuVettedItem>> parseTemuPaste({
    required String rawText,
    String queryTag = '',
    String currency = 'JOD',
    double? budgetJod,
    bool compareLocalJordan = true,
    bool saveToBoard = true,
  }) async {
    final resp = await http
        .post(
          _uri('/api/temu/parse-paste'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'raw_text': rawText,
            'query_tag': queryTag,
            'currency': currency,
            'budget_jod': budgetJod,
            'compare_local_jordan': compareLocalJordan,
            'save_to_board': saveToBoard,
          }),
        )
        .timeout(const Duration(seconds: 35));
    final data = await _decodeResponse(resp);
    return (data['items'] as List<dynamic>? ?? [])
        .map((e) => TemuVettedItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<List<TemuVettedItem>> getTemuVetted({String? query}) async {
    final resp = await http
        .get(_uri('/api/temu/vetted', query != null ? {'q': query} : null))
        .timeout(const Duration(seconds: 12));
    final data = await _decodeResponse(resp);
    return (data['items'] as List<dynamic>? ?? [])
        .map((e) => TemuVettedItem.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<void> deleteTemuVetted(int id) async {
    final resp =
        await http.delete(_uri('/api/temu/vetted/$id')).timeout(const Duration(seconds: 12));
    await _decodeResponse(resp);
  }

  Future<({List<LocalShop> shops, List<String> areas, List<String> categories})> getShops({
    String? query,
    String? area,
    String? category,
  }) async {
    final params = <String, String>{};
    if (query != null && query.trim().isNotEmpty) params['q'] = query.trim();
    if (area != null && area != 'All') params['area'] = area;
    if (category != null && category != 'All') params['category'] = category;

    final resp = await http
        .get(_uri('/api/shops', params))
        .timeout(const Duration(seconds: 12));
    final data = await _decodeResponse(resp);
    return (
      shops: (data['shops'] as List<dynamic>? ?? [])
          .map((e) => LocalShop.fromJson(e as Map<String, dynamic>))
          .toList(),
      areas: (data['areas'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
      categories:
          (data['categories'] as List<dynamic>? ?? []).map((e) => e.toString()).toList(),
    );
  }
}
