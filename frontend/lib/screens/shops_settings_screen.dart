import 'package:flutter/material.dart';

import '../models/deal_models.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/deal_cards.dart';
import '../widgets/glass_kit.dart';

class ShopsDirectoryPage extends StatefulWidget {
  final ApiClient api;
  const ShopsDirectoryPage({super.key, required this.api});

  @override
  State<ShopsDirectoryPage> createState() => _ShopsDirectoryPageState();
}

class _ShopsDirectoryPageState extends State<ShopsDirectoryPage> {
  final _searchCtrl = TextEditingController();
  List<LocalShop> _shops = [];
  List<String> _areas = ['All'];
  String _selectedArea = 'All';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final res = await widget.api.getShops(
        query: _searchCtrl.text.trim(),
        area: _selectedArea,
      );
      if (!mounted) return;
      setState(() {
        _shops = res.shops;
        _areas = ['All', ...res.areas];
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ft = context.ft;

    return Scaffold(
      backgroundColor: ft.canvas,
      appBar: AppBar(
        title: Text('Jordan Shops (${_shops.length})'),
      ),
      body: AmbientBackdrop(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 880),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: TextField(
                    controller: _searchCtrl,
                    onSubmitted: (_) => _load(),
                    decoration: InputDecoration(
                      hintText: 'Search shop, street, or repair...',
                      prefixIcon: Icon(Icons.search_rounded, color: ft.emerald),
                      suffixIcon: IconButton(
                        onPressed: _load,
                        icon: Icon(Icons.arrow_forward_rounded, color: ft.textSecondary),
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  height: 38,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    itemCount: _areas.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (_, i) {
                      final area = _areas[i];
                      final selected = _selectedArea == area;
                      return GestureDetector(
                        onTap: () {
                          setState(() => _selectedArea = area);
                          _load();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: selected ? ft.emeraldSoft : ft.surfaceCard,
                            border: Border.all(
                              color: selected
                                  ? ft.emerald.withValues(alpha: 0.4)
                                  : ft.hairline,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              area,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                                color: selected ? ft.emerald : ft.textSecondary,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                Expanded(
                  child: _loading
                      ? Center(
                          child: CircularProgressIndicator(
                              color: ft.emerald, strokeWidth: 2.5),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                          itemCount: _shops.length,
                          itemBuilder: (ctx, i) {
                            final s = _shops[i];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: FintechCard(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 13),
                                borderRadius: 18,
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            s.shop,
                                            style: TextStyle(
                                              fontSize: 14.5,
                                              fontWeight: FontWeight.w700,
                                              color: ft.textPrimary,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            '${s.area}${s.address.isNotEmpty ? ' · ${s.address}' : ''}',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12.5,
                                              color: ft.textSecondary,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (s.phone.isNotEmpty) ...[
                                      const SizedBox(width: 8),
                                      GlassIconButton(
                                        icon: Icons.call_rounded,
                                        tooltip: s.phone,
                                        accentColor: ft.emerald,
                                        onPressed: () =>
                                            openExternalUrl(ctx, 'tel:${s.phone}'),
                                      ),
                                    ],
                                    if (s.website.isNotEmpty) ...[
                                      const SizedBox(width: 8),
                                      GlassIconButton(
                                        icon: Icons.arrow_outward_rounded,
                                        tooltip: s.website,
                                        onPressed: () => openExternalUrl(ctx, s.website),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

void showSettingsSheet({
  required BuildContext context,
  required ApiClient api,
  required ThemeMode themeMode,
  required ValueChanged<ThemeMode> onThemeModeChanged,
}) {
  ThemeMode currentMode = themeMode;

  showGlassSheet<void>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) {
        final ft = ctx.ft;
        return Padding(
          padding: const EdgeInsets.fromLTRB(22, 4, 22, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Appearance & Engine',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  color: ft.textPrimary,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 16),
              Text('THEME MODE', style: FintechType.microLabel(ctx)),
              const SizedBox(height: 10),
              FintechSegmented<ThemeMode>(
                items: const [
                  (ThemeMode.system, 'System'),
                  (ThemeMode.light, 'Light'),
                  (ThemeMode.dark, 'Dark'),
                ],
                value: currentMode,
                onChanged: (mode) {
                  setSheet(() => currentMode = mode);
                  onThemeModeChanged(mode);
                },
              ),
              const SizedBox(height: 20),
              FintechCard(
                padding: const EdgeInsets.all(14),
                backgroundColor: ft.surfaceElevated,
                borderRadius: 16,
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: ft.emeraldSoft,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(Icons.offline_bolt_rounded,
                          size: 19, color: ft.emerald),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        '100% on-device Dart & Flutter engine — live 25-store Jordan scraper & Temu landed-cost math with zero external backend.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: ft.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}
