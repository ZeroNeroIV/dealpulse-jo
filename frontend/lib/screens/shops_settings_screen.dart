import 'package:flutter/material.dart';

import '../models/deal_models.dart';
import '../services/api_client.dart';
import '../widgets/deal_cards.dart';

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
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text('Jordan Shops (${_shops.length})')),
      body: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
                child: TextField(
                  controller: _searchCtrl,
                  onSubmitted: (_) => _load(),
                  decoration: InputDecoration(
                    hintText: 'Search shop, street, or repair...',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: IconButton(
                      onPressed: _load,
                      icon: const Icon(Icons.arrow_forward_rounded),
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 44,
                child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  scrollDirection: Axis.horizontal,
                  itemCount: _areas.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, i) {
                    final area = _areas[i];
                    return ChoiceChip(
                      label: Text(area),
                      selected: _selectedArea == area,
                      onSelected: (_) {
                        setState(() => _selectedArea = area);
                        _load();
                      },
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              Expanded(
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                        itemCount: _shops.length,
                        separatorBuilder: (_, _) => const Divider(),
                        itemBuilder: (ctx, i) {
                          final s = _shops[i];
                          return ListTile(
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                            title: Text(
                              s.shop,
                              style: textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              '${s.area}${s.address.isNotEmpty ? ' · ${s.address}' : ''}',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodySmall
                                  ?.copyWith(color: scheme.onSurfaceVariant),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (s.phone.isNotEmpty)
                                  IconButton(
                                    tooltip: s.phone,
                                    onPressed: () =>
                                        openExternalUrl(ctx, 'tel:${s.phone}'),
                                    icon: const Icon(Icons.call_outlined, size: 20),
                                  ),
                                if (s.website.isNotEmpty)
                                  IconButton(
                                    tooltip: s.website,
                                    onPressed: () => openExternalUrl(ctx, s.website),
                                    icon: const Icon(Icons.open_in_new_rounded, size: 20),
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
              ),
            ],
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
  final urlCtrl = TextEditingController(text: api.baseUrl);
  ThemeMode currentMode = themeMode;

  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheet) => Padding(
        padding: EdgeInsets.fromLTRB(
          24,
          4,
          24,
          MediaQuery.viewInsetsOf(ctx).bottom + 28,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Settings',
              style: Theme.of(ctx)
                  .textTheme
                  .titleLarge
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 16),
            Text('Theme', style: Theme.of(ctx).textTheme.labelLarge),
            const SizedBox(height: 8),
            SegmentedButton<ThemeMode>(
              segments: const [
                ButtonSegment(value: ThemeMode.system, label: Text('System')),
                ButtonSegment(value: ThemeMode.light, label: Text('Light')),
                ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
              ],
              selected: {currentMode},
              onSelectionChanged: (s) {
                setSheet(() => currentMode = s.first);
                onThemeModeChanged(s.first);
              },
            ),
            const SizedBox(height: 20),
            Text('Server URL (for Mobile)', style: Theme.of(ctx).textTheme.labelLarge),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: urlCtrl,
                    decoration: const InputDecoration(hintText: 'http://localhost:8000'),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: () async {
                    await api.setBaseUrl(urlCtrl.text);
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Server URL saved: ${api.baseUrl}')),
                      );
                    }
                  },
                  child: const Text('Save'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}
