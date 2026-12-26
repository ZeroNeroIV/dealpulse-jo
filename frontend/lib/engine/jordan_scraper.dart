import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:html/parser.dart' as html_parser;
import 'package:http/http.dart' as http;

import '../models/deal_models.dart';
import 'spec_engine.dart';

const Map<String, String> _requestHeaders = {
  'User-Agent':
      'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36',
  'Accept-Language': 'en-US,en;q=0.9,ar;q=0.8',
};

const Set<String> _usedKeywords = {
  'used', 'pre-owned', 'preowned', 'refurbished', 'renewed', 'open box',
  'open-box', 'second hand', 'second-hand', 'مستعمل', 'مجدد', 'بحالة ممتازة',
};

class StoreConfig {
  final String id;
  final String name;
  final String baseUrl;
  final String searchUrl;
  final String area;
  final List<String> categories;
  final List<String> cardSelectors;
  final List<String> titleSelectors;
  final List<String> priceSelectors;
  final List<String> linkSelectors;
  final bool isShopifyJson;
  final bool decimalComma3;

  const StoreConfig({
    required this.id,
    required this.name,
    required this.baseUrl,
    required this.searchUrl,
    required this.area,
    required this.categories,
    this.cardSelectors = const [],
    this.titleSelectors = const [],
    this.priceSelectors = const [],
    this.linkSelectors = const [],
    this.isShopifyJson = false,
    this.decimalComma3 = false,
  });
}

const List<StoreConfig> jordanStores = [
  // --- OpenCart Stores ---
  StoreConfig(
    id: 'citycenter', name: 'City Center', baseUrl: 'https://citycenter.jo',
    searchUrl: 'https://citycenter.jo/index.php?route=product/search&search={query}',
    area: 'Gardens', categories: ['pc', 'laptops', 'gaming', 'accessories', 'monitors'],
    cardSelectors: ['.product-layout', '.product-thumb'],
    titleSelectors: ['.name a', 'h4 a', 'h3 a', '.name', 'h4'],
    priceSelectors: ['.price-new', '.price'],
    linkSelectors: ['.name a', 'h4 a', '.image a', 'a[href]'],
  ),
  StoreConfig(
    id: 'gts', name: 'GTS Jordan', baseUrl: 'https://gts.jo',
    searchUrl: 'https://gts.jo/index.php?route=product/search&search={query}',
    area: 'Amman / Online', categories: ['pc', 'laptops', 'gaming', 'monitors', 'mobiles', 'accessories'],
    cardSelectors: ['.product-thumb', '.product-layout'],
    titleSelectors: ['.name a', 'h4 a', '.caption a', 'h4', '.name'],
    priceSelectors: ['.price-new', '.price'],
    linkSelectors: ['.name a', 'h4 a', 'a[href]'],
  ),
  StoreConfig(
    id: 'os_jo', name: 'Oriental Store', baseUrl: 'https://os-jo.com',
    searchUrl: 'https://os-jo.com/index.php?route=product/search&search={query}',
    area: 'Gardens', categories: ['pc', 'gaming', 'laptops', 'accessories'],
    cardSelectors: ['.card', '.product-layout', '.product-thumb'],
    titleSelectors: ['.card-title a', 'h5 a', 'h4 a', '.name a', 'h5', 'h4', '.card-title'],
    priceSelectors: ['.price-new', '.price', '.card-text'],
    linkSelectors: ['.card-title a', 'h5 a', 'h4 a', 'a[href]'],
  ),
  StoreConfig(
    id: 'taipei', name: 'Taipei Computer', baseUrl: 'https://taipeicomputer.jo',
    searchUrl: 'https://taipeicomputer.jo/index.php?route=product/search&search={query}',
    area: 'Gardens', categories: ['pc', 'gaming', 'monitors', 'accessories'],
    cardSelectors: ['.product', '.product-layout', '.product-thumb'],
    titleSelectors: ['.name a', 'h4 a', 'h3 a', '.name'],
    priceSelectors: ['.price-new', '.price'],
    linkSelectors: ['.name a', 'h4 a', 'a[href]'],
  ),
  StoreConfig(
    id: 'compujordan', name: 'Compu Jordan', baseUrl: 'https://compujordan.com',
    searchUrl: 'https://compujordan.com/index.php?route=product/search&search={query}',
    area: 'Gardens', categories: ['pc', 'laptops', 'gaming', 'monitors', 'accessories'],
    cardSelectors: ['.product-thumb', '.product-layout'],
    titleSelectors: ['h4 a', '.name a', 'h3 a', 'h4', '.name'],
    priceSelectors: ['.price-new', '.price'],
    linkSelectors: ['h4 a', '.name a', 'a[href]'],
  ),
  StoreConfig(
    id: 'gds', name: 'Green Dara Stars (GDS)', baseUrl: 'https://gds.jo',
    searchUrl: 'https://gds.jo/index.php?route=product/search&search={query}',
    area: 'Gardens', categories: ['pc', 'laptops', 'accessories', 'electronics'],
    cardSelectors: ['.product-layout', '.product-thumb'],
    titleSelectors: ['h4 a', '.name a', 'h3 a', 'h4'],
    priceSelectors: ['.price-new', '.price'],
    linkSelectors: ['h4 a', '.name a', 'a[href]'],
  ),
  StoreConfig(
    id: 'numberone', name: 'Number One Store', baseUrl: 'https://numberonestore.net',
    searchUrl: 'https://numberonestore.net/index.php?route=product/search&search={query}',
    area: 'Al-Waha / Khalda', categories: ['pc', 'gaming', 'laptops', 'monitors', 'accessories'],
    cardSelectors: ['.product-layout', '.product-thumb'],
    titleSelectors: ['.name a', 'h4 a', 'h3 a', '.name'],
    priceSelectors: ['.price-new', '.price'],
    linkSelectors: ['.name a', 'h4 a', 'a[href]'],
  ),
  StoreConfig(
    id: 'smartsystems', name: 'Smart Systems', baseUrl: 'https://smartsystems.jo',
    searchUrl: 'https://smartsystems.jo/index.php?route=product/search&search={query}',
    area: 'Gardens', categories: ['laptops', 'pc', 'accessories', 'monitors'],
    cardSelectors: ['.product-layout', '.product-thumb'],
    titleSelectors: ['.name a', 'h4 a', 'h3 a', '.name'],
    priceSelectors: ['.price-new', '.price'],
    linkSelectors: ['.name a', 'h4 a', 'a[href]'],
  ),
  StoreConfig(
    id: 'cse', name: 'CSE Jordan', baseUrl: 'https://cse.jo',
    searchUrl: 'https://cse.jo/index.php?route=product/search&search={query}',
    area: 'Tla Al-Ali / Khalda', categories: ['accessories', 'pc', 'gaming', 'electronics'],
    cardSelectors: ['.product-layout', '.product-thumb'],
    titleSelectors: ['h4 a', '.name a', 'h3 a', 'h4'],
    priceSelectors: ['.price-new', '.price'],
    linkSelectors: ['h4 a', '.name a', 'a[href]'],
  ),
  StoreConfig(
    id: 'midteks', name: 'MIDTeks', baseUrl: 'https://midteks.com',
    searchUrl: 'https://midteks.com/index.php?route=product/search&search={query}',
    area: 'Shmeisani / Gardens', categories: ['laptops', 'pc', 'accessories', 'electronics'],
    cardSelectors: ['.product-thumb', '.product-layout'],
    titleSelectors: ['h4 a', '.name a', 'h3 a', 'h4'],
    priceSelectors: ['.price-new', '.price'],
    linkSelectors: ['h4 a', '.name a', 'a[href]'],
  ),
  // --- WooCommerce Stores ---
  StoreConfig(
    id: 'pccircle', name: 'PC Circle', baseUrl: 'https://pccircle.com',
    searchUrl: 'https://pccircle.com/?s={query}&post_type=product',
    area: 'Sports City / Univ. St', categories: ['pc', 'gaming', 'laptops', 'monitors', 'accessories'],
    cardSelectors: ['.product-grid-item', '.wd-product', 'div.product.type-product'],
    titleSelectors: ['.wd-entities-title a', '.woocommerce-loop-product__title', 'h3 a', 'h2 a'],
    priceSelectors: ['ins .woocommerce-Price-amount', '.woocommerce-Price-amount', '.price'],
    linkSelectors: ['.wd-entities-title a', 'a.product-image-link', 'a[href]'],
  ),
  StoreConfig(
    id: 'pcyard', name: 'PC Yard', baseUrl: 'https://store.pcyard.net',
    searchUrl: 'https://store.pcyard.net/?s={query}&post_type=product',
    area: 'Amman (New & Used)', categories: ['pc', 'gaming', 'laptops', 'monitors', 'accessories'],
    cardSelectors: ['div.product.type-product', '.product-grid-item', '.wd-product'],
    titleSelectors: ['.wd-entities-title a', '.woocommerce-loop-product__title', 'h3 a', 'h2 a'],
    priceSelectors: ['ins .woocommerce-Price-amount', '.woocommerce-Price-amount', '.price'],
    linkSelectors: ['.wd-entities-title a', 'a.product-image-link', 'a[href]'],
  ),
  StoreConfig(
    id: 'wetechjo', name: 'WeTechJo', baseUrl: 'https://wetechjo.com',
    searchUrl: 'https://wetechjo.com/?s={query}&post_type=product',
    area: 'Amman / Online', categories: ['pc', 'laptops', 'gaming', 'monitors', 'accessories'],
    cardSelectors: ['li.product', 'div.product.type-product'],
    titleSelectors: ['.woocommerce-loop-product__title', 'h2 a', 'h3 a', 'h2'],
    priceSelectors: ['ins .woocommerce-Price-amount', '.woocommerce-Price-amount', '.price'],
    linkSelectors: ['a.woocommerce-LoopProduct-link', 'h2 a', 'a[href]'],
  ),
  StoreConfig(
    id: 'iservice', name: 'iService Jordan', baseUrl: 'https://iservicejo.com',
    searchUrl: 'https://iservicejo.com/?s={query}&post_type=product',
    area: 'Gardens (New & Used)', categories: ['mobiles', 'laptops', 'pc', 'gaming', 'accessories', 'electronics'],
    cardSelectors: ['div.product.type-product', 'li.product'],
    titleSelectors: ['.woocommerce-loop-product__title', '.wd-entities-title a', 'h2 a', 'h3 a'],
    priceSelectors: ['ins .woocommerce-Price-amount', '.woocommerce-Price-amount', '.price'],
    linkSelectors: ['a.woocommerce-LoopProduct-link', '.wd-entities-title a', 'a[href]'],
  ),
  StoreConfig(
    id: 'leaders', name: 'Leaders Center', baseUrl: 'https://leaders.jo',
    searchUrl: 'https://leaders.jo/en/?s={query}&post_type=product',
    area: 'Amman Branches', categories: ['mobiles', 'laptops', 'electronics', 'accessories'],
    cardSelectors: ['div.product.type-product', 'li.product'],
    titleSelectors: ['.wd-entities-title a', '.woocommerce-loop-product__title', 'h3 a', 'h2 a', 'h3', 'h2'],
    priceSelectors: ['ins .woocommerce-Price-amount', '.woocommerce-Price-amount', '.price'],
    linkSelectors: ['.wd-entities-title a', 'a.woocommerce-LoopProduct-link', 'a[href]'],
  ),
  StoreConfig(
    id: 'albadeel', name: 'Albadeel Mobile', baseUrl: 'https://albadeelstore.com',
    searchUrl: 'https://albadeelstore.com/?s={query}&post_type=product',
    area: 'Amman (8+ Branches)', categories: ['mobiles', 'accessories', 'electronics'],
    cardSelectors: ['div.product.type-product', 'li.product'],
    titleSelectors: ['.woocommerce-loop-product__title', 'h2 a', 'h3 a'],
    priceSelectors: ['ins .woocommerce-Price-amount', '.woocommerce-Price-amount', '.price'],
    linkSelectors: ['a.woocommerce-LoopProduct-link', 'h2 a', 'a[href]'],
    decimalComma3: true,
  ),
  StoreConfig(
    id: 'officejo', name: 'OfficeJo', baseUrl: 'https://officejo.com',
    searchUrl: 'https://officejo.com/?s={query}&post_type=product',
    area: 'Amman / Online', categories: ['laptops', 'pc', 'accessories', 'electronics'],
    cardSelectors: ['li.product', 'div.product.type-product'],
    titleSelectors: ['.woocommerce-loop-product__title', 'h2 a', 'h3 a'],
    priceSelectors: ['ins .woocommerce-Price-amount', '.woocommerce-Price-amount', '.price'],
    linkSelectors: ['a.woocommerce-LoopProduct-link', 'h2 a', 'a[href]'],
  ),
  StoreConfig(
    id: 'ammanzone', name: 'AmmanZone', baseUrl: 'https://ammanzone.com',
    searchUrl: 'https://ammanzone.com/?s={query}&post_type=product',
    area: 'Amman / Online', categories: ['laptops', 'electronics', 'accessories'],
    cardSelectors: ['div.product.type-product', 'li.product'],
    titleSelectors: ['.woocommerce-loop-product__title', 'h2 a', 'h3 a'],
    priceSelectors: ['ins .woocommerce-Price-amount', '.woocommerce-Price-amount', '.price'],
    linkSelectors: ['a.woocommerce-LoopProduct-link', 'h2 a', 'a[href]'],
  ),
  StoreConfig(
    id: 'yellowstore', name: 'Yellow Store', baseUrl: 'https://yellowstore.jo',
    searchUrl: 'https://yellowstore.jo/?s={query}&post_type=product',
    area: 'Online (Jordan)', categories: ['accessories', 'mobiles', 'electronics'],
    cardSelectors: ['li.product', 'div.product.type-product'],
    titleSelectors: ['.woocommerce-loop-product__title', 'h2 a', 'h3 a'],
    priceSelectors: ['ins .woocommerce-Price-amount', '.woocommerce-Price-amount', '.price'],
    linkSelectors: ['a.woocommerce-LoopProduct-link', 'h2 a', 'a[href]'],
  ),
  // --- Shopify Predictive Search JSON Stores ---
  StoreConfig(
    id: 'compume', name: 'CompuMe', baseUrl: 'https://www.compume.jo',
    searchUrl: 'https://www.compume.jo/search/suggest.json?q={query}&resources[type]=product&resources[limit]=15',
    area: 'Gardens', categories: ['pc', 'laptops', 'gaming', 'monitors', 'accessories'],
    isShopifyJson: true,
  ),
  StoreConfig(
    id: 'sammanpc', name: 'Alsamman Computers', baseUrl: 'https://sammanpc.com',
    searchUrl: 'https://sammanpc.com/search/suggest.json?q={query}&resources[type]=product&resources[limit]=15',
    area: 'Amman & Irbid', categories: ['pc', 'laptops', 'gaming', 'monitors', 'accessories'],
    isShopifyJson: true,
  ),
  StoreConfig(
    id: 'igeek', name: 'iGeek Megastore', baseUrl: 'https://igeekjo.com',
    searchUrl: 'https://igeekjo.com/search/suggest.json?q={query}&resources[type]=product&resources[limit]=15',
    area: 'Sweifieh & Gardens', categories: ['gaming', 'pc', 'monitors', 'accessories'],
    isShopifyJson: true,
  ),
  StoreConfig(
    id: 'gameon', name: 'GameOn JO', baseUrl: 'https://gameonjo.com',
    searchUrl: 'https://gameonjo.com/search/suggest.json?q={query}&resources[type]=product&resources[limit]=15',
    area: 'Sweifieh', categories: ['gaming', 'pc', 'monitors', 'accessories'],
    isShopifyJson: true,
  ),
  StoreConfig(
    id: 'estorejo', name: 'Smart Cloud / eStore', baseUrl: 'https://estorejo.com',
    searchUrl: 'https://estorejo.com/search/suggest.json?q={query}&resources[type]=product&resources[limit]=15',
    area: 'Khalda', categories: ['mobiles', 'laptops', 'accessories', 'electronics'],
    isShopifyJson: true,
  ),
  StoreConfig(
    id: 'cart', name: 'Cart.jo (Jo-Cell)', baseUrl: 'https://cart.jo',
    searchUrl: 'https://cart.jo/search/suggest.json?q={query}&resources[type]=product&resources[limit]=15',
    area: 'Online (Jordan)', categories: ['laptops', 'pc', 'gaming', 'mobiles', 'electronics', 'accessories'],
    isShopifyJson: true,
  ),
];

List<LocalShop>? _cachedShops;

Future<List<LocalShop>> loadBundledShops() async {
  if (_cachedShops != null) return _cachedShops!;
  try {
    final raw = await rootBundle.loadString('assets/amman_irbid_shops.csv');
    final rows = _parseCsv(raw);
    if (rows.length <= 1) {
      _cachedShops = const [];
      return _cachedShops!;
    }
    final shops = <LocalShop>[];
    for (final row in rows.skip(1)) {
      if (row.isEmpty || row[0].trim().isEmpty) continue;
      String col(int idx) => idx < row.length ? row[idx].trim() : '';
      shops.add(LocalShop(
        shop: col(0),
        category: col(1),
        area: col(2),
        whatTheySell: col(3),
        address: col(4),
        phone: col(5),
        website: col(6),
      ));
    }
    _cachedShops = shops;
    return shops;
  } catch (_) {
    return const [];
  }
}

List<List<String>> _parseCsv(String input) {
  final rows = <List<String>>[];
  final row = <String>[];
  final field = StringBuffer();
  bool inQuotes = false;

  final text = input.startsWith('\uFEFF') ? input.substring(1) : input;
  for (int i = 0; i < text.length; i++) {
    final ch = text[i];
    if (inQuotes) {
      if (ch == '"') {
        if (i + 1 < text.length && text[i + 1] == '"') {
          field.write('"');
          i++;
        } else {
          inQuotes = false;
        }
      } else {
        field.write(ch);
      }
    } else {
      if (ch == '"') {
        inQuotes = true;
      } else if (ch == ',') {
        row.add(field.toString());
        field.clear();
      } else if (ch == '\r') {
        continue;
      } else if (ch == '\n') {
        row.add(field.toString());
        field.clear();
        rows.add(List<String>.from(row));
        row.clear();
      } else {
        field.write(ch);
      }
    }
  }
  if (field.isNotEmpty || row.isNotEmpty) {
    row.add(field.toString());
    rows.add(row);
  }
  return rows;
}

LocalShop? _findShopForBaseUrl(String baseUrl, List<LocalShop> shops) {
  final host = Uri.tryParse(baseUrl)?.host.toLowerCase().replaceFirst('www.', '') ?? '';
  if (host.isEmpty) return null;
  for (final s in shops) {
    final web = s.website
        .toLowerCase()
        .replaceFirst('https://', '')
        .replaceFirst('http://', '')
        .replaceFirst('www.', '')
        .replaceAll(RegExp(r'/$'), '');
    if (web.isNotEmpty && (web == host || host.endsWith(web) || web.endsWith(host))) {
      return s;
    }
  }
  return null;
}

double? parseJodPrice(String rawText, {bool decimalComma3 = false}) {
  if (rawText.trim().isEmpty) return null;
  var cleaned = rawText.split(RegExp(r'Ex\s*Tax', caseSensitive: false)).first;
  cleaned = cleaned.replaceAll(RegExp(r'\s*\.\s*'), '.');
  final match = RegExp(r'\d+(?:[.,]\d+)*').firstMatch(cleaned);
  if (match == null) return null;
  var numStr = match.group(0)!;

  if (numStr.contains(',') && numStr.contains('.')) {
    if (numStr.lastIndexOf(',') > numStr.lastIndexOf('.')) {
      numStr = numStr.replaceAll('.', '').replaceAll(',', '.');
    } else {
      numStr = numStr.replaceAll(',', '');
    }
  } else if (numStr.contains(',')) {
    if (decimalComma3 && RegExp(r'^\d+,\d{3}$').hasMatch(numStr)) {
      numStr = numStr.replaceAll(',', '.');
    } else if (RegExp(r'^\d+,\d{1,2}$').hasMatch(numStr)) {
      numStr = numStr.replaceAll(',', '.');
    } else {
      numStr = numStr.replaceAll(',', '');
    }
  } else if (RegExp(r'^\d{1,3}(?:\.\d{3})+$').hasMatch(numStr)) {
    if (RegExp(r'^\d+\.\d{3}$').hasMatch(numStr) &&
        (decimalComma3 || (double.tryParse(numStr) ?? 0) >= 1.0)) {
      final frac = numStr.split('.')[1];
      if (!frac.endsWith('0')) {
        numStr = numStr.replaceAll('.', '');
      }
    } else {
      numStr = numStr.replaceAll('.', '');
    }
  }

  final val = double.tryParse(numStr);
  if (val == null || val <= 0) return null;
  return double.parse(val.toStringAsFixed(2));
}

String _detectCondition(String text) {
  final low = text.toLowerCase();
  return _usedKeywords.any(low.contains) ? 'used/refurbished' : 'new';
}

bool _detectInStock(String text) {
  final low = text.toLowerCase();
  const out = ['out of stock', 'sold out', 'غير متوفر', 'نفذت الكمية'];
  return !out.any(low.contains);
}

double _computeRelevance(String query, String title) {
  final qTokens = RegExp(r'[a-z0-9]+')
      .allMatches(query.toLowerCase())
      .map((m) => m.group(0)!)
      .where((t) => t.length > 1)
      .toList();
  if (qTokens.isEmpty) return 0.0;
  final tLow = title.toLowerCase();
  final matched = qTokens.where(tLow.contains).length;
  var score = matched / qTokens.length;

  final qLow = query.toLowerCase();
  if (!accessoryKeywords.any(qLow.contains) && accessoryKeywords.any(tLow.contains)) {
    score *= 0.35;
  }
  if (tLow.contains(qLow)) score += 0.25;
  return score > 1.5 ? 1.5 : score;
}

String _resolveUrl(String baseUrl, String href) {
  if (href.trim().isEmpty) return baseUrl;
  try {
    return Uri.parse(baseUrl).resolve(href.trim()).toString();
  } catch (_) {
    return baseUrl;
  }
}

List<RawProduct> _parseStoreHtml(
  StoreConfig store,
  String html,
  String query,
  LocalShop? shopInfo,
) {
  final doc = html_parser.parse(html);
  var cards = <dynamic>[];
  for (final sel in store.cardSelectors) {
    final found = doc.querySelectorAll(sel);
    if (found.isNotEmpty) {
      cards = found;
      break;
    }
  }

  final results = <RawProduct>[];
  final seenUrls = <String>{};

  for (final card in cards.take(30)) {
    String title = '';
    for (final sel in store.titleSelectors) {
      final el = card.querySelector(sel);
      final txt = el?.text.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '';
      if (txt.isNotEmpty) {
        title = txt;
        break;
      }
    }
    if (title.length < 3) continue;

    String priceRaw = '';
    for (final sel in store.priceSelectors) {
      final el = card.querySelector(sel);
      final txt = el?.text.replaceAll(RegExp(r'\s+'), ' ').trim() ?? '';
      if (txt.isNotEmpty) {
        priceRaw = txt;
        break;
      }
    }
    final priceJod = parseJodPrice(priceRaw, decimalComma3: store.decimalComma3);

    String href = '';
    for (final sel in store.linkSelectors) {
      final el = card.querySelector(sel);
      final attr = el?.attributes['href'] ?? '';
      if (attr.isNotEmpty) {
        href = attr;
        break;
      }
    }
    final fullUrl = _resolveUrl(store.baseUrl, href);
    if (!seenUrls.add(fullUrl)) continue;

    final rel = _computeRelevance(query, title);
    if (rel < 0.35) continue;

    final cardText = card.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    final sampleText = cardText.length > 200 ? cardText.substring(0, 200) : cardText;

    results.add(RawProduct(
      title: title,
      priceJod: priceJod,
      priceRaw: priceRaw,
      store: store.name,
      storeId: store.id,
      storeArea: store.area,
      shopAddress: shopInfo?.address ?? store.area,
      shopPhone: shopInfo?.phone ?? '',
      condition: _detectCondition('$title $sampleText'),
      inStock: _detectInStock(cardText),
      url: fullUrl,
      imageUrl: null,
      relevance: rel,
    ));
  }

  return results;
}

List<RawProduct> _parseShopifyJson(
  StoreConfig store,
  Map<String, dynamic> data,
  String query,
  LocalShop? shopInfo,
) {
  final resources = data['resources'] as Map<String, dynamic>?;
  final res = resources?['results'] as Map<String, dynamic>?;
  final products = res?['products'] as List<dynamic>? ?? const [];

  final results = <RawProduct>[];
  final seenUrls = <String>{};

  for (final item in products) {
    if (item is! Map<String, dynamic>) continue;
    final title = (item['title'] ?? '').toString().trim();
    if (title.length < 3) continue;
    final rel = _computeRelevance(query, title);
    if (rel < 0.35) continue;

    final href = (item['url'] ?? '').toString().split('?').first;
    final fullUrl = _resolveUrl(store.baseUrl, href);
    if (!seenUrls.add(fullUrl)) continue;

    final priceStr = (item['price'] ?? '').toString().trim();
    double? priceVal = double.tryParse(priceStr);
    if (priceVal != null && priceVal <= 0) priceVal = null;
    priceVal ??= parseJodPrice(priceStr);
    if (priceVal != null) {
      priceVal = double.parse(priceVal.toStringAsFixed(2));
    }

    final available = item['available'] != false;
    final body = (item['body'] ?? '').toString();
    final bodySlice = body.length > 200 ? body.substring(0, 200) : body;

    results.add(RawProduct(
      title: title,
      priceJod: priceVal,
      priceRaw: priceStr.isNotEmpty ? '$priceStr JOD' : '',
      store: store.name,
      storeId: store.id,
      storeArea: store.area,
      shopAddress: shopInfo?.address ?? store.area,
      shopPhone: shopInfo?.phone ?? '',
      condition: _detectCondition('$title $bodySlice'),
      inStock: available,
      url: fullUrl,
      imageUrl: null,
      relevance: rel,
    ));
  }

  return results;
}

Future<http.Response?> _fetchUrl(http.Client client, String url) async {
  // Native Android/iOS/Desktop: direct fast HTTP fetch with zero CORS issues!
  if (!kIsWeb) {
    try {
      final resp = await client
          .get(Uri.parse(url), headers: _requestHeaders)
          .timeout(const Duration(seconds: 8));
      return resp.statusCode == 200 ? resp : null;
    } catch (_) {
      return null;
    }
  }

  // On static Web (GitHub Pages): try direct first, then read-only CORS relay for public retail pages.
  try {
    final direct = await client.get(Uri.parse(url)).timeout(const Duration(seconds: 5));
    if (direct.statusCode == 200) return direct;
  } catch (_) {}

  try {
    final proxied = 'https://api.allorigins.win/raw?url=${Uri.encodeComponent(url)}';
    final resp = await client.get(Uri.parse(proxied)).timeout(const Duration(seconds: 10));
    return resp.statusCode == 200 ? resp : null;
  } catch (_) {
    return null;
  }
}

Future<JordanSearchResult> searchJordanStoresOnDevice({
  required String query,
  String category = 'all',
  double? maxPrice,
  double? minPrice,
  String condition = 'any',
  int limit = 35,
}) async {
  final plan = buildQueryPlan(query, requestedCategory: category);
  final targetStores = (plan.category != 'all')
      ? jordanStores.where((s) => s.categories.contains(plan.category)).toList()
      : List<StoreConfig>.from(jordanStores);

  final shops = await loadBundledShops();
  final client = http.Client();
  final allRaw = <RawProduct>[];
  final storesOk = <String>{};

  try {
    final futures = <Future<void>>[];
    for (final store in targetStores) {
      final shopInfo = _findShopForBaseUrl(store.baseUrl, shops);
      for (final subq in plan.subqueries) {
        final url = store.searchUrl.replaceAll('{query}', Uri.encodeQueryComponent(subq));
        futures.add(() async {
          final resp = await _fetchUrl(client, url);
          if (resp == null) return;
          try {
            final body = utf8.decode(resp.bodyBytes, allowMalformed: true);
            final parsed = store.isShopifyJson
                ? _parseShopifyJson(
                    store,
                    jsonDecode(body) as Map<String, dynamic>,
                    subq,
                    shopInfo,
                  )
                : _parseStoreHtml(store, body, subq, shopInfo);
            storesOk.add(store.id);
            allRaw.addAll(parsed);
          } catch (_) {}
        }());
      }
    }
    await Future.wait(futures);
  } finally {
    client.close();
  }

  final ranked = scoreAndRankResults(
    allRaw,
    plan: plan,
    maxPrice: maxPrice,
    minPrice: minPrice,
    condition: condition,
  );

  return JordanSearchResult(
    query: plan.originalQuery,
    expandedSubqueries: plan.subqueries,
    isGeneralQuery: plan.isGeneralQuery,
    category: plan.category,
    storesQueried: targetStores.length,
    storesSucceeded: storesOk.length,
    totalMatches: ranked.results.length,
    bestOverall: ranked.bestOverall,
    bestNew: ranked.bestNew,
    bestUsed: ranked.bestUsed,
    alternatives: ranked.alternatives,
    results: ranked.results.take(limit).toList(),
  );
}
