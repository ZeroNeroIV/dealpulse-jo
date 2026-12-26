import 'dart:math' as math;

import '../models/deal_models.dart';

class QueryPlan {
  final String originalQuery;
  final List<String> subqueries;
  final String category;
  final bool isGeneralQuery;
  final bool excludePrebuiltPc;
  final double? minPlausibleJod;
  final RegExp? requiredPattern;
  final RegExp? forbiddenPattern;

  const QueryPlan({
    required this.originalQuery,
    required this.subqueries,
    required this.category,
    required this.isGeneralQuery,
    required this.excludePrebuiltPc,
    this.minPlausibleJod,
    this.requiredPattern,
    this.forbiddenPattern,
  });
}

class _ExpansionRule {
  final String category;
  final List<String> subqueries;
  final String requiredPattern;
  final String forbiddenPattern;
  final bool excludePrebuiltPc;
  final double minPlausibleJod;

  const _ExpansionRule({
    required this.category,
    required this.subqueries,
    required this.requiredPattern,
    required this.forbiddenPattern,
    required this.excludePrebuiltPc,
    required this.minPlausibleJod,
  });
}

const Map<String, _ExpansionRule> _generalExpansions = {
  'gpu': _ExpansionRule(
    category: 'pc',
    subqueries: ['RTX', 'RX'],
    requiredPattern:
        r'\b(rtx|gtx|rx\s*\d{3,4}|radeon|geforce|arc\s*[ab]\d{3}|graphics\s*card|vga)\b',
    forbiddenPattern:
        r'\b(processor|motherboard|power\s*supply|psu|monitor|cooling|cooler|waterblock|case|chassis|fan|chair|desk)\b',
    excludePrebuiltPc: true,
    minPlausibleJod: 85.0,
  ),
  'graphics card': _ExpansionRule(
    category: 'pc',
    subqueries: ['RTX', 'RX'],
    requiredPattern:
        r'\b(rtx|gtx|rx\s*\d{3,4}|radeon|geforce|arc\s*[ab]\d{3}|graphics\s*card|vga)\b',
    forbiddenPattern:
        r'\b(processor|motherboard|power\s*supply|psu|monitor|cooling|cooler|case|chassis)\b',
    excludePrebuiltPc: true,
    minPlausibleJod: 85.0,
  ),
  'video card': _ExpansionRule(
    category: 'pc',
    subqueries: ['RTX', 'RX'],
    requiredPattern:
        r'\b(rtx|gtx|rx\s*\d{3,4}|radeon|geforce|arc\s*[ab]\d{3}|graphics\s*card|vga)\b',
    forbiddenPattern:
        r'\b(processor|motherboard|power\s*supply|psu|monitor|cooler|case)\b',
    excludePrebuiltPc: true,
    minPlausibleJod: 85.0,
  ),
  'cpu': _ExpansionRule(
    category: 'pc',
    subqueries: ['Ryzen', 'Core i5', 'Core i7'],
    requiredPattern:
        r'\b(ryzen|core\s*i[3579]|core\s*ultra|threadripper|xeon|processor|cpu)\b',
    forbiddenPattern:
        r'\b(motherboard|cooler|cooling|liquid|aio|paste|fan|case|rtx|rx\s*\d)\b',
    excludePrebuiltPc: true,
    minPlausibleJod: 45.0,
  ),
  'processor': _ExpansionRule(
    category: 'pc',
    subqueries: ['Ryzen', 'Core i5', 'Core i7'],
    requiredPattern:
        r'\b(ryzen|core\s*i[3579]|core\s*ultra|threadripper|xeon|processor|cpu)\b',
    forbiddenPattern:
        r'\b(motherboard|cooler|cooling|liquid|aio|paste|fan|case|rtx|rx\s*\d)\b',
    excludePrebuiltPc: true,
    minPlausibleJod: 45.0,
  ),
  'monitor': _ExpansionRule(
    category: 'monitors',
    subqueries: ['Monitor', 'Gaming Monitor'],
    requiredPattern: r'\b(monitor|hz|oled|ips|qhd|uhd|curved)\b',
    forbiddenPattern:
        r'\b(arm|mount|stand|bracket|cable|light\s*bar|laptop|notebook|tablet)\b',
    excludePrebuiltPc: true,
    minPlausibleJod: 55.0,
  ),
  'laptop': _ExpansionRule(
    category: 'laptops',
    subqueries: ['Laptop', 'ThinkPad', 'ASUS TUF'],
    requiredPattern:
        r'\b(laptop|notebook|macbook|thinkpad|vivobook|ideapad|tuf|loq|rog|katana|victus|omen|nitro|zenbook|inspiron|latitude|elitebook|probook|pavilion|surface)\b',
    forbiddenPattern:
        r'\b(bag|backpack|sleeve|cooling\s*pad|charger|adapter|stand|skin|battery)\b',
    excludePrebuiltPc: false,
    minPlausibleJod: 180.0,
  ),
  'gaming laptop': _ExpansionRule(
    category: 'laptops',
    subqueries: ['Gaming Laptop', 'ASUS TUF', 'Lenovo LOQ'],
    requiredPattern:
        r'\b(laptop|notebook|tuf|loq|rog|katana|cyborg|victus|omen|nitro|predator|legion|helios|strix|zephyrus|thin|stealth)\b',
    forbiddenPattern:
        r'\b(bag|backpack|sleeve|cooling\s*pad|charger|stand|chair|desk)\b',
    excludePrebuiltPc: false,
    minPlausibleJod: 380.0,
  ),
  'ssd': _ExpansionRule(
    category: 'pc',
    subqueries: ['NVMe SSD', 'SSD 1TB'],
    requiredPattern: r'\b(ssd|nvme|m\.2|solid\s*state)\b',
    forbiddenPattern: r'\b(enclosure|heatsink|adapter|laptop|desktop|gaming\s*pc)\b',
    excludePrebuiltPc: true,
    minPlausibleJod: 18.0,
  ),
  'ram': _ExpansionRule(
    category: 'pc',
    subqueries: ['DDR5', 'DDR4'],
    requiredPattern: r'\b(ddr[345]|ram|dimm|sodimm|memory)\b',
    forbiddenPattern:
        r'\b(rtx|gtx|rx\s*\d|laptop|phone|iphone|galaxy|tablet|motherboard|vga|graphics)\b',
    excludePrebuiltPc: true,
    minPlausibleJod: 15.0,
  ),
  'phone': _ExpansionRule(
    category: 'mobiles',
    subqueries: ['iPhone', 'Galaxy S', 'Xiaomi'],
    requiredPattern:
        r'\b(iphone|galaxy|pixel|xiaomi|redmi|poco|oneplus|honor|huawei|oppo|realme|nothing\s*phone|motorola)\b',
    forbiddenPattern:
        r'\b(case|cover|glass|protector|charger|cable|watch|buds|earbuds|airpods|ipad|tab)\b',
    excludePrebuiltPc: false,
    minPlausibleJod: 70.0,
  ),
  'smartphone': _ExpansionRule(
    category: 'mobiles',
    subqueries: ['iPhone', 'Galaxy S', 'Xiaomi'],
    requiredPattern:
        r'\b(iphone|galaxy|pixel|xiaomi|redmi|poco|oneplus|honor|huawei|oppo|realme|motorola)\b',
    forbiddenPattern:
        r'\b(case|cover|glass|protector|charger|cable|watch|buds|airpods|ipad|tab)\b',
    excludePrebuiltPc: false,
    minPlausibleJod: 70.0,
  ),
  'console': _ExpansionRule(
    category: 'gaming',
    subqueries: ['PS5', 'Nintendo Switch', 'Xbox Series'],
    requiredPattern:
        r'\b(ps5|playstation\s*5|nintendo\s*switch|xbox\s*series|steam\s*deck|rog\s*ally)\b',
    forbiddenPattern:
        r'\b(controller|dualsense|skin|cover|stand|dock|charger|headset|game\s*disc|gift\s*card)\b',
    excludePrebuiltPc: false,
    minPlausibleJod: 140.0,
  ),
  'headset': _ExpansionRule(
    category: 'accessories',
    subqueries: ['Gaming Headset', 'Headset'],
    requiredPattern:
        r'\b(headset|headphone|headphones|cloud\s*ii|cloud\s*iii|arctis|kraken|blackshark|barracuda)\b',
    forbiddenPattern: r'\b(stand|holder|earpad|cushion|cable|splitter)\b',
    excludePrebuiltPc: false,
    minPlausibleJod: 12.0,
  ),
  'keyboard': _ExpansionRule(
    category: 'accessories',
    subqueries: ['Mechanical Keyboard', 'Gaming Keyboard'],
    requiredPattern: r'\b(keyboard|mechanical|60%|65%|75%|tkl)\b',
    forbiddenPattern: r'\b(keycap|switch\s*pack|wrist\s*rest|lube|puller|cable|cover)\b',
    excludePrebuiltPc: false,
    minPlausibleJod: 12.0,
  ),
  'mouse': _ExpansionRule(
    category: 'accessories',
    subqueries: ['Gaming Mouse', 'Logitech G'],
    requiredPattern:
        r'\b(mouse|superlight|deathadder|viper|basilisk|g502|g305|aerox|model\s*o)\b',
    forbiddenPattern:
        r'\b(mousepad|mouse\s*pad|skate|grip|tape|bungee|receiver|keyboard)\b',
    excludePrebuiltPc: false,
    minPlausibleJod: 10.0,
  ),
  'power bank': _ExpansionRule(
    category: 'accessories',
    subqueries: ['Power Bank', 'Anker Power'],
    requiredPattern: r'\b(power\s*bank|powerbank|mah|portable\s*charger)\b',
    forbiddenPattern: r'\b(case|pouch|cable\s*only)\b',
    excludePrebuiltPc: false,
    minPlausibleJod: 8.0,
  ),
};

const Set<String> accessoryKeywords = {
  'case', 'cover', 'sleeve', 'bag', 'cable', 'adapter', 'charger',
  'screen protector', 'tempered glass', 'sticker', 'skin', 'stand',
  'holder', 'mount', 'bracket', 'riser', 'support', 'sag',
  'mousepad', 'mouse pad', 'cleaning', 'strap', 'band', 'pouch',
  'dock', 'hub', 'thermal paste', 'thermal pad', 'keycap', 'keycaps',
  'earpad', 'earpads', 'cushion', 'replacement', 'refill', 'empty',
  'box only', 'dummy', 'screw', 'fan grill', 'splitter', 'extender',
};

final List<RegExp> _prebuiltMarkers = [
  r'\bgaming\s+pc\b',
  r'\bdesktop\s+pc\b',
  r'\bpc\s+build\b',
  r'\bworkstation\b',
  r'\bcustom\s+pc\b',
  r'\bfull\s+pc\b',
  r'\bpc\s+bundle\b',
  r'\ball[- ]in[- ]one\b',
  r'\blaptop\b',
  r'\bnotebook\b',
  r'\bvivobook\b',
  r'\bideapad\b',
  r'\bthinkpad\b',
  r'\bmacbook\b',
  r'\btuf\s+gaming\s+[af]\d',
  r'\brog\s+strix\s+g\d',
  r'\bloq\s+1[56]\b',
  r'\bkatana\b',
  r'\bcyborg\b',
  r'\bvictus\b',
  r'\bomen\b',
  r'\bpredator\s+helios\b',
  r'\bnitro\s+[5v]\b',
].map((p) => RegExp(p, caseSensitive: false)).toList();

final List<(RegExp, String, int, String)> _gpuTiers = [
  (RegExp(r'rtx\s*5090', caseSensitive: false), 'RTX 5090', 100, '4K Flagship'),
  (RegExp(r'rtx\s*5080', caseSensitive: false), 'RTX 5080', 92, '4K High-Refresh'),
  (RegExp(r'rtx\s*4090', caseSensitive: false), 'RTX 4090', 93, '4K Flagship'),
  (RegExp(r'rtx\s*5070\s*ti', caseSensitive: false), 'RTX 5070 Ti', 86, '1440p/4K Enthusiast'),
  (RegExp(r'rx\s*9070\s*xt', caseSensitive: false), 'RX 9070 XT', 84, '1440p/4K Enthusiast'),
  (RegExp(r'rtx\s*4080\s*super', caseSensitive: false), 'RTX 4080 Super', 87, '4K Ultra'),
  (RegExp(r'rtx\s*4080', caseSensitive: false), 'RTX 4080', 85, '4K Ultra'),
  (RegExp(r'rx\s*7900\s*xtx', caseSensitive: false), 'RX 7900 XTX', 86, '4K High-VRAM'),
  (RegExp(r'rx\s*7900\s*xt', caseSensitive: false), 'RX 7900 XT', 80, '1440p/4K'),
  (RegExp(r'rtx\s*5070', caseSensitive: false), 'RTX 5070', 78, '1440p Sweet Spot'),
  (RegExp(r'rx\s*9070', caseSensitive: false), 'RX 9070', 77, '1440p Sweet Spot'),
  (RegExp(r'rtx\s*4070\s*ti\s*super', caseSensitive: false), 'RTX 4070 Ti Super', 81, '1440p/4K 16GB'),
  (RegExp(r'rtx\s*4070\s*ti', caseSensitive: false), 'RTX 4070 Ti', 77, '1440p High-FPS'),
  (RegExp(r'rtx\s*4070\s*super', caseSensitive: false), 'RTX 4070 Super', 75, '1440p Sweet Spot'),
  (RegExp(r'rx\s*7900\s*gre', caseSensitive: false), 'RX 7900 GRE', 75, '1440p 16GB'),
  (RegExp(r'rx\s*7800\s*xt', caseSensitive: false), 'RX 7800 XT', 73, '1440p 16GB Value'),
  (RegExp(r'rtx\s*4070', caseSensitive: false), 'RTX 4070', 70, '1440p Efficient'),
  (RegExp(r'rtx\s*5060\s*ti', caseSensitive: false), 'RTX 5060 Ti', 68, '1080p/1440p Modern'),
  (RegExp(r'rx\s*9060\s*xt', caseSensitive: false), 'RX 9060 XT', 66, '1080p/1440p Value'),
  (RegExp(r'rx\s*7700\s*xt', caseSensitive: false), 'RX 7700 XT', 66, '1440p Value'),
  (RegExp(r'rtx\s*4060\s*ti', caseSensitive: false), 'RTX 4060 Ti', 62, '1080p Ultra / 1440p'),
  (RegExp(r'rtx\s*5060', caseSensitive: false), 'RTX 5060', 60, '1080p High-FPS'),
  (RegExp(r'rtx\s*3080\s*ti', caseSensitive: false), 'RTX 3080 Ti', 72, '1440p Prev-Gen'),
  (RegExp(r'rtx\s*3080', caseSensitive: false), 'RTX 3080', 68, '1440p Prev-Gen'),
  (RegExp(r'rtx\s*3070\s*ti', caseSensitive: false), 'RTX 3070 Ti', 61, '1440p Prev-Gen'),
  (RegExp(r'rtx\s*3070', caseSensitive: false), 'RTX 3070', 59, '1440p Prev-Gen'),
  (RegExp(r'arc\s*b580', caseSensitive: false), 'Intel Arc B580', 57, '1080p/1440p 12GB'),
  (RegExp(r'rtx\s*4060', caseSensitive: false), 'RTX 4060', 55, '1080p Sweet Spot'),
  (RegExp(r'rx\s*7600\s*xt', caseSensitive: false), 'RX 7600 XT', 56, '1080p 16GB'),
  (RegExp(r'rx\s*7600', caseSensitive: false), 'RX 7600', 52, '1080p Value'),
  (RegExp(r'rtx\s*3060\s*ti', caseSensitive: false), 'RTX 3060 Ti', 55, '1080p/1440p'),
  (RegExp(r'rtx\s*3060', caseSensitive: false), 'RTX 3060', 48, '1080p Entry/Mid'),
  (RegExp(r'rx\s*6750\s*xt', caseSensitive: false), 'RX 6750 XT', 60, '1440p 12GB'),
  (RegExp(r'rx\s*6700\s*xt', caseSensitive: false), 'RX 6700 XT', 58, '1440p 12GB'),
  (RegExp(r'rx\s*6650\s*xt', caseSensitive: false), 'RX 6650 XT', 50, '1080p Value'),
  (RegExp(r'rx\s*6600\s*xt', caseSensitive: false), 'RX 6600 XT', 48, '1080p Value'),
  (RegExp(r'rx\s*6600', caseSensitive: false), 'RX 6600', 44, '1080p Budget'),
  (RegExp(r'rtx\s*3050', caseSensitive: false), 'RTX 3050', 35, '1080p Entry'),
  (RegExp(r'gtx\s*1660\s*super', caseSensitive: false), 'GTX 1660 Super', 34, '1080p Legacy'),
  (RegExp(r'gtx\s*1650', caseSensitive: false), 'GTX 1650', 26, '1080p Basic'),
  (RegExp(r'rx\s*580', caseSensitive: false), 'RX 580', 25, '1080p Legacy'),
  (RegExp(r'gt\s*1030|gt\s*730|gt\s*710', caseSensitive: false), 'Display Adapter', 12, 'Basic Display'),
];

final List<(RegExp, String, int)> _cpuTiers = [
  (RegExp(r'9950x3d|9800x3d', caseSensitive: false), 'Ryzen X3D Flagship', 98),
  (RegExp(r'7800x3d|7950x3d', caseSensitive: false), 'Ryzen 7000 X3D', 92),
  (RegExp(r'9950x|9900x|ultra\s*9|14900k|13900k', caseSensitive: false), 'Flagship CPU', 90),
  (RegExp(r'9700x|7900x|7700x|ultra\s*7|14700k|13700k', caseSensitive: false), 'High-End CPU', 82),
  (RegExp(r'9600x|7600x|7600|7500f|ultra\s*5|14600k|13600k', caseSensitive: false), 'Mid-Range CPU', 74),
  (RegExp(r'5700x3d|5800x3d', caseSensitive: false), 'AM4 Gaming King', 75),
  (RegExp(r'5700x|5800x|14400f|13400f|12600k', caseSensitive: false), 'Upper-Budget CPU', 64),
  (RegExp(r'5600x|5600|12400f|12400', caseSensitive: false), 'Budget Gaming CPU', 56),
  (RegExp(r'5500|3600|12100f|i3[- ]1[234]', caseSensitive: false), 'Entry CPU', 42),
];

QueryPlan buildQueryPlan(String query, {String requestedCategory = 'all'}) {
  final qClean = query.trim().replaceAll(RegExp(r'\s+'), ' ');
  final qLow = qClean.toLowerCase();

  final exp = _generalExpansions[qLow];
  if (exp != null) {
    return QueryPlan(
      originalQuery: qClean,
      subqueries: exp.subqueries,
      category: requestedCategory != 'all' ? requestedCategory : exp.category,
      isGeneralQuery: true,
      excludePrebuiltPc: exp.excludePrebuiltPc,
      minPlausibleJod: exp.minPlausibleJod,
      requiredPattern: RegExp(exp.requiredPattern, caseSensitive: false),
      forbiddenPattern: RegExp(exp.forbiddenPattern, caseSensitive: false),
    );
  }

  final isGpuSpecific =
      RegExp(r'\b(rtx|gtx|rx|arc)\s*[a-z]?\d{3,4}', caseSensitive: false).hasMatch(qLow);
  final isCpuSpecific =
      RegExp(r'\b(ryzen|core\s*i[3579]|core\s*ultra)\b', caseSensitive: false).hasMatch(qLow);
  final wantsSystem =
      RegExp(r'\b(laptop|pc|build|desktop|notebook|macbook)\b', caseSensitive: false)
          .hasMatch(qLow);

  String inferredCat = requestedCategory;
  if (inferredCat == 'all') {
    if (isGpuSpecific ||
        isCpuSpecific ||
        ['nvme', 'ssd', 'ddr5', 'ddr4', 'motherboard', 'psu'].any(qLow.contains)) {
      inferredCat = 'pc';
    } else if (['laptop', 'macbook', 'thinkpad', 'vivobook', 'ideapad'].any(qLow.contains)) {
      inferredCat = 'laptops';
    } else if (['iphone', 'galaxy', 'pixel', 'xiaomi', 'redmi', 'phone'].any(qLow.contains)) {
      inferredCat = 'mobiles';
    } else if (['monitor', 'hz', 'oled', 'ultrawide'].any(qLow.contains)) {
      inferredCat = 'monitors';
    } else if (['ps5', 'xbox', 'switch', 'dualsense', 'playstation'].any(qLow.contains)) {
      inferredCat = 'gaming';
    }
  }

  return QueryPlan(
    originalQuery: qClean,
    subqueries: [qClean],
    category: inferredCat,
    isGeneralQuery: false,
    excludePrebuiltPc: (isGpuSpecific || isCpuSpecific) && !wantsSystem,
    minPlausibleJod: (isGpuSpecific && !wantsSystem) ? 75.0 : null,
  );
}

({String? tierLabel, double perfScore, List<String> specTags}) extractSpecs(String title) {
  final low = title.toLowerCase();
  final tags = <String>[];
  double perf = 40.0;
  String? tier;

  for (final g in _gpuTiers) {
    if (g.$1.hasMatch(low)) {
      tier = g.$2;
      perf = math.max(perf, g.$3.toDouble());
      tags.add(g.$2);
      tags.add(g.$4);
      break;
    }
  }

  final vramM =
      RegExp(r'\b(4|6|8|10|12|16|20|24|32)\s*gb\b(?:\s*gddr\d[x]?)?').firstMatch(low);
  if (vramM != null &&
      (tier != null || low.contains('gddr') || low.contains('vga') || low.contains('graphics'))) {
    final vram = int.parse(vramM.group(1)!);
    tags.add('${vram}GB VRAM');
    if (vram >= 16) {
      perf += 5;
    } else if (vram >= 12) {
      perf += 3;
    } else if (vram <= 6) {
      perf -= 4;
    }
  }

  for (final c in _cpuTiers) {
    if (c.$1.hasMatch(low)) {
      tier ??= c.$2;
      perf = math.max(perf, c.$3.toDouble());
      tags.add(c.$2);
      break;
    }
  }

  final tbM = RegExp(r'\b(\d+(?:\.\d+)?)\s*tb\b').firstMatch(low);
  if (tbM != null) {
    final tb = double.parse(tbM.group(1)!);
    final label = tb == tb.truncateToDouble() ? '${tb.toInt()}TB' : '${tb}TB';
    tags.add(label);
    if (['ssd', 'nvme', 'm.2', 'gen4', 'gen5'].any(low.contains)) {
      perf = math.max(perf, math.min(95.0, 50.0 + tb * 18.0));
      if (low.contains('gen5') || low.contains('pcie 5')) {
        tags.add('PCIe Gen5');
        perf += 8;
      } else if (low.contains('gen4') || low.contains('pcie 4')) {
        tags.add('PCIe Gen4');
        perf += 4;
      }
    }
  }

  final hzM = RegExp(r'\b(60|75|100|120|144|165|170|180|200|240|280|300|360)\s*hz\b')
      .firstMatch(low);
  if (hzM != null) {
    final hz = int.parse(hzM.group(1)!);
    tags.add('${hz}Hz');
    perf = math.max(perf, 40.0 + math.min(45.0, hz / 6.0));
  }
  if (RegExp(r'\b(4k|uhd|3840\s*x\s*2160)\b').hasMatch(low)) {
    tags.add('4K UHD');
    perf += 12;
  } else if (RegExp(r'\b(2k|qhd|wqhd|1440p|2560\s*x\s*1440)\b').hasMatch(low)) {
    tags.add('1440p QHD');
    perf += 8;
  } else if (RegExp(r'\b(fhd|1080p|1920\s*x\s*1080)\b').hasMatch(low)) {
    tags.add('1080p FHD');
  }

  for (final panel in ['oled', 'qd-oled', 'mini-led', 'ips', 'va']) {
    if (RegExp('\\b$panel\\b').hasMatch(low)) {
      tags.add(panel.toUpperCase());
      if (panel.contains('oled')) {
        perf += 15;
      } else if (panel == 'ips') {
        perf += 4;
      }
      break;
    }
  }

  final mahM = RegExp(r'\b(\d{4,5})\s*mah\b').firstMatch(low);
  if (mahM != null) {
    final mah = int.parse(mahM.group(1)!);
    tags.add('${mah}mAh');
    perf = math.max(perf, math.min(85.0, 35.0 + mah / 500.0));
  }

  final wattM = RegExp(r'\b(\d{2,4})\s*w\b').firstMatch(low);
  if (wattM != null) {
    final w = int.parse(wattM.group(1)!);
    if (w >= 15 && w <= 1600) tags.add('${w}W');
  }

  if (RegExp(r'\b(triple\s*fan|3x|gaming\s*oc|tuf|strix|aorus|nitro\+|suprim|proart)\b')
      .hasMatch(low)) {
    tags.add('Premium Cooler');
    perf += 3;
  } else if (RegExp(r'\b(dual|windforce|ventus|pulse|challenger|eagle)\b').hasMatch(low)) {
    tags.add('Dual Cooler');
  }

  final dedup = <String>[];
  for (final t in tags) {
    if (!dedup.contains(t)) dedup.add(t);
    if (dedup.length == 5) break;
  }

  return (
    tierLabel: tier,
    perfScore: double.parse(math.min(perf, 105.0).toStringAsFixed(1)),
    specTags: dedup,
  );
}

bool isPrebuiltOrLaptop(String title) => _prebuiltMarkers.any((r) => r.hasMatch(title));

bool isAccessoryListing(String title, String query) {
  final qLow = query.toLowerCase();
  final tLow = title.toLowerCase();
  if (accessoryKeywords.any(qLow.contains)) return false;
  return accessoryKeywords.any(tLow.contains);
}

class RawProduct {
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
  final double relevance;

  const RawProduct({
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
    required this.relevance,
  });
}

({
  DealProduct? bestOverall,
  DealProduct? bestNew,
  DealProduct? bestUsed,
  List<DealAlternative> alternatives,
  List<DealProduct> results,
}) scoreAndRankResults(
  List<RawProduct> items, {
  required QueryPlan plan,
  double? maxPrice,
  double? minPrice,
  String condition = 'any',
}) {
  final enriched = <(DealProduct, double)>[];
  final seen = <String>{};

  for (final raw in items) {
    final dedupKey = '${raw.storeId}|${raw.url.isNotEmpty ? raw.url : raw.title.toLowerCase()}';
    if (!seen.add(dedupKey)) continue;

    if (condition != 'any' && raw.condition != condition) continue;
    if (isAccessoryListing(raw.title, plan.originalQuery)) continue;
    if (plan.excludePrebuiltPc && isPrebuiltOrLaptop(raw.title)) continue;
    if (plan.requiredPattern != null && !plan.requiredPattern!.hasMatch(raw.title)) continue;
    if (plan.forbiddenPattern != null && plan.forbiddenPattern!.hasMatch(raw.title)) continue;
    if (plan.minPlausibleJod != null &&
        raw.priceJod != null &&
        raw.priceJod! < plan.minPlausibleJod!) {
      continue;
    }
    if (maxPrice != null && raw.priceJod != null && raw.priceJod! > maxPrice) continue;
    if (minPrice != null && raw.priceJod != null && raw.priceJod! < minPrice) continue;

    final specs = extractSpecs(raw.title);
    final perf = specs.perfScore;
    double valueScore;

    if (raw.priceJod != null && raw.priceJod! > 0) {
      final efficiency = (perf / math.pow(raw.priceJod!, 0.55)) * 4.2;
      final double fit;
      if (maxPrice != null) {
        final util = math.min(raw.priceJod! / math.max(maxPrice, 1.0), 1.0);
        fit = (perf * 0.55) + (efficiency * 0.35) + (util * 12.0);
      } else {
        fit = (perf * 0.45) + (efficiency * 0.55);
      }
      valueScore = double.parse(math.min(99.5, math.max(10.0, fit)).toStringAsFixed(1));
    } else {
      valueScore = double.parse((perf * 0.3).toStringAsFixed(1));
    }

    if (!raw.inStock) {
      valueScore = double.parse((valueScore * 0.55).toStringAsFixed(1));
    }

    final product = DealProduct(
      source: 'jordan',
      title: raw.title,
      priceJod: raw.priceJod,
      priceRaw: raw.priceRaw,
      store: raw.store,
      storeId: raw.storeId,
      storeArea: raw.storeArea,
      shopAddress: raw.shopAddress,
      shopPhone: raw.shopPhone,
      condition: raw.condition,
      inStock: raw.inStock,
      url: raw.url,
      imageUrl: raw.imageUrl,
      valueScore: valueScore,
      perfScore: perf,
      tierLabel: specs.tierLabel,
      specTags: specs.specTags,
      specSummary: specs.specTags.take(3).join(' · '),
    );

    enriched.add((product, raw.relevance));
  }

  enriched.sort((a, b) {
    final pa = a.$1;
    final pb = b.$1;
    final stockA = (pa.inStock && pa.priceJod != null) ? 0 : 1;
    final stockB = (pb.inStock && pb.priceJod != null) ? 0 : 1;
    if (stockA != stockB) return stockA.compareTo(stockB);

    if (plan.isGeneralQuery || maxPrice != null) {
      final vCmp = pb.valueScore.compareTo(pa.valueScore);
      if (vCmp != 0) return vCmp;
      return (pa.priceJod ?? 999999).compareTo(pb.priceJod ?? 999999);
    } else {
      final relA = a.$2 >= 0.75 ? 0 : 1;
      final relB = b.$2 >= 0.75 ? 0 : 1;
      if (relA != relB) return relA.compareTo(relB);
      final pCmp = (pa.priceJod ?? 999999).compareTo(pb.priceJod ?? 999999);
      if (pCmp != 0) return pCmp;
      return pb.valueScore.compareTo(pa.valueScore);
    }
  });

  final sorted = enriched.map((e) => e.$1).toList();
  final pricedInStock = sorted.where((x) => x.priceJod != null && x.inStock).toList();
  final pool =
      pricedInStock.isNotEmpty ? pricedInStock : sorted.where((x) => x.priceJod != null).toList();

  final bestOverall = pool.isNotEmpty ? pool.first : (sorted.isNotEmpty ? sorted.first : null);
  final newItems = pool.where((x) => x.condition == 'new').toList();
  final usedItems = pool.where((x) => x.condition != 'new').toList();

  DealProduct? bestNew;
  if (newItems.isNotEmpty) {
    newItems.sort((a, b) => a.priceJod!.compareTo(b.priceJod!));
    bestNew = newItems.first;
  }
  DealProduct? bestUsed;
  if (usedItems.isNotEmpty) {
    usedItems.sort((a, b) => a.priceJod!.compareTo(b.priceJod!));
    bestUsed = usedItems.first;
  }

  return (
    bestOverall: bestOverall,
    bestNew: bestNew,
    bestUsed: bestUsed,
    alternatives: _pickThreeAlternatives(bestOverall, pool),
    results: sorted,
  );
}

List<DealAlternative> _pickThreeAlternatives(DealProduct? winner, List<DealProduct> pool) {
  if (winner == null || pool.length < 2) return const [];

  final usedUrls = <String>{winner.url};
  final alts = <DealAlternative>[];
  final wPrice = winner.priceJod ?? 0.0;

  // Alt 1: Different store or condition swap
  final alt1Cands = pool
      .where((x) => !usedUrls.contains(x.url) && (x.storeId != winner.storeId || x.condition != winner.condition))
      .toList();
  if (alt1Cands.isNotEmpty) {
    alt1Cands.sort((a, b) {
      final cA = a.condition != winner.condition ? 0 : 1;
      final cB = b.condition != winner.condition ? 0 : 1;
      if (cA != cB) return cA.compareTo(cB);
      return ((a.priceJod ?? wPrice) - wPrice).abs().compareTo(((b.priceJod ?? wPrice) - wPrice).abs());
    });
    final alt1 = alt1Cands.first;
    usedUrls.add(alt1.url);
    alts.add(DealAlternative(
      slot: 'Alternative 1',
      kind: alt1.condition != winner.condition ? 'Condition Swap' : 'Next-Best Store',
      reason: alt1.condition != winner.condition
          ? '${alt1.condition} at ${alt1.store}'
          : 'Also available at ${alt1.store}',
      product: alt1,
    ));
  }

  // Alt 2: Budget / Value Pick
  final cheaper = pool
      .where((x) => !usedUrls.contains(x.url) && x.priceJod != null && x.priceJod! < wPrice * 0.96)
      .toList();
  if (cheaper.isNotEmpty) {
    cheaper.sort((a, b) => b.valueScore.compareTo(a.valueScore));
    final alt2 = cheaper.first;
    usedUrls.add(alt2.url);
    final save = (wPrice - alt2.priceJod!).round();
    alts.add(DealAlternative(
      slot: 'Alternative 2',
      kind: 'Budget Value',
      reason: 'Saves $save JOD · Value ${alt2.valueScore.toStringAsFixed(0)}',
      product: alt2,
    ));
  }

  // Alt 3: Step-Up / Comparable Rival
  final stepUp = pool
      .where((x) =>
          !usedUrls.contains(x.url) &&
          (x.perfScore > winner.perfScore ||
              (x.tierLabel != null && x.tierLabel != winner.tierLabel)))
      .toList();
  if (stepUp.isNotEmpty) {
    stepUp.sort((a, b) {
      final p = b.perfScore.compareTo(a.perfScore);
      return p != 0 ? p : b.valueScore.compareTo(a.valueScore);
    });
    final alt3 = stepUp.first;
    usedUrls.add(alt3.url);
    final diff = ((alt3.priceJod ?? wPrice) - wPrice).round();
    final diffLabel = diff > 0 ? '+$diff JOD' : '${diff.abs()} JOD less';
    alts.add(DealAlternative(
      slot: 'Alternative 3',
      kind: 'Step-Up / Rival',
      reason: '${alt3.tierLabel ?? "Rival"} ($diffLabel)',
      product: alt3,
    ));
  }

  final remaining = pool.where((x) => !usedUrls.contains(x.url)).toList();
  while (alts.length < 3 && remaining.isNotEmpty) {
    final nxt = remaining.removeAt(0);
    usedUrls.add(nxt.url);
    alts.add(DealAlternative(
      slot: 'Alternative ${alts.length + 1}',
      kind: 'Verified Option',
      reason: '${nxt.store} · ${nxt.priceJod?.toStringAsFixed(0) ?? "?"} JOD',
      product: nxt,
    ));
  }

  return alts;
}
