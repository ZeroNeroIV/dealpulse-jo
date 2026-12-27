import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/deal_models.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/deal_cards.dart';
import '../widgets/glass_kit.dart';

class SearchScreen extends StatefulWidget {
  final ApiClient api;
  final VoidCallback onJumpToTemuVetter;

  const SearchScreen({
    super.key,
    required this.api,
    required this.onJumpToTemuVetter,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _queryCtrl = TextEditingController();
  final _budgetCtrl = TextEditingController();

  bool _jordanSwitch = true;
  bool _temuSwitch = true;
  String _condition = 'any';
  bool _loading = false;
  bool _showAllResults = false;
  String? _error;
  UnifiedSearchResponse? _response;

  static const _quickPicks = [
    (label: 'GPU', sub: 'RTX & RX', icon: Icons.memory_rounded),
    (label: 'Monitor', sub: '144Hz–240Hz', icon: Icons.desktop_windows_outlined),
    (label: 'Laptop', sub: 'Gaming & Work', icon: Icons.laptop_mac_rounded),
    (label: 'SSD', sub: 'NVMe Gen4', icon: Icons.sd_storage_outlined),
    (label: 'Phone', sub: 'New & Used', icon: Icons.smartphone_rounded),
    (label: 'PS5', sub: 'Consoles', icon: Icons.sports_esports_outlined),
  ];

  @override
  void dispose() {
    _queryCtrl.dispose();
    _budgetCtrl.dispose();
    super.dispose();
  }

  Future<void> _runSearch([String? overrideQuery]) async {
    final q = (overrideQuery ?? _queryCtrl.text).trim();
    if (q.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Type a product or category like GPU or Monitor')),
      );
      return;
    }
    if (!_jordanSwitch && !_temuSwitch) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Turn on Jordan Tech or Temu first')),
      );
      return;
    }
    if (overrideQuery != null) {
      _queryCtrl.text = overrideQuery;
    }

    FocusScope.of(context).unfocus();
    setState(() {
      _loading = true;
      _error = null;
      _showAllResults = false;
    });

    try {
      final res = await widget.api.search(
        query: q,
        budgetJod: double.tryParse(_budgetCtrl.text.trim()),
        condition: _condition,
        jordan: _jordanSwitch,
        temu: _temuSwitch,
      );
      if (!mounted) return;
      setState(() {
        _response = res;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _trackQuery(String query, double? budget) async {
    try {
      await widget.api.addWatchlist(
        query: query,
        maxPriceJod: budget,
        jordanEnabled: _jordanSwitch,
        temuEnabled: _temuSwitch,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Tracking "$query" automatically')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  String _conditionLabel(String c) {
    if (c == 'new') return 'New';
    if (c == 'used/refurbished') return 'Used';
    return 'All';
  }

  @override
  Widget build(BuildContext context) {
    final ft = context.ft;
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            topInset + 74,
            20,
            bottomInset + 112,
          ),
          children: [
            // Linear Command-Palette Search Card
            FintechCard(
              borderRadius: 22,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
                    child: Row(
                      children: [
                        Icon(Icons.search_rounded, size: 21, color: ft.emerald),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _queryCtrl,
                            textInputAction: TextInputAction.search,
                            onSubmitted: (_) => _runSearch(),
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w500,
                              color: ft.textPrimary,
                            ),
                            decoration: InputDecoration(
                              hintText: 'Search GPU, RTX 5070, Monitor, SSD...',
                              filled: false,
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding: const EdgeInsets.symmetric(vertical: 12),
                              suffixIcon: _queryCtrl.text.isNotEmpty
                                  ? IconButton(
                                      icon: Icon(Icons.close_rounded,
                                          size: 18, color: ft.textTertiary),
                                      onPressed: () {
                                        _queryCtrl.clear();
                                        setState(() {});
                                      },
                                    )
                                  : null,
                            ),
                            onChanged: (_) => setState(() {}),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Divider(color: ft.hairline, height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                    child: Row(
                      children: [
                        // Inline optional budget pill
                        Expanded(
                          child: Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            decoration: BoxDecoration(
                              color: ft.surfaceInput,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: ft.hairline),
                            ),
                            child: Row(
                              children: [
                                Text(
                                  'MAX',
                                  style: FintechType.microLabel(
                                    context,
                                    color: ft.textTertiary,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: TextField(
                                    controller: _budgetCtrl,
                                    keyboardType:
                                        const TextInputType.numberWithOptions(decimal: true),
                                    textInputAction: TextInputAction.search,
                                    onSubmitted: (_) => _runSearch(),
                                    style: FintechType.price(
                                      context,
                                      size: 14,
                                      weight: FontWeight.w600,
                                    ),
                                    decoration: const InputDecoration(
                                      hintText: 'Optional',
                                      isDense: true,
                                      filled: false,
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                  ),
                                ),
                                Text(
                                  'JOD',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: ft.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Condition dropdown pill
                        PopupMenuButton<String>(
                          initialValue: _condition,
                          onSelected: (v) => setState(() => _condition = v),
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'any', child: Text('All conditions')),
                            PopupMenuItem(value: 'new', child: Text('New only')),
                            PopupMenuItem(
                              value: 'used/refurbished',
                              child: Text('Used / Open-Box'),
                            ),
                          ],
                          child: Container(
                            height: 40,
                            padding: const EdgeInsets.symmetric(horizontal: 11),
                            decoration: BoxDecoration(
                              color: ft.surfaceInput,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: ft.hairline),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _conditionLabel(_condition),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: ft.textPrimary,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(Icons.keyboard_arrow_down_rounded,
                                    size: 17, color: ft.textSecondary),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        // Action button
                        SizedBox(
                          height: 40,
                          child: FilledButton(
                            onPressed: _loading ? null : () => _runSearch(),
                            style: FilledButton.styleFrom(
                              minimumSize: const Size(44, 40),
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _loading
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Text('Scan'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 12),

            // Two independent fintech source switches
            Row(
              children: [
                Expanded(
                  child: _FintechSourceSwitch(
                    label: 'Jordan Tech',
                    subtitle: '25 live stores',
                    accent: ft.emerald,
                    value: _jordanSwitch,
                    onChanged: (v) => setState(() => _jordanSwitch = v),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _FintechSourceSwitch(
                    label: 'Temu',
                    subtitle: 'Landed + vet',
                    accent: ft.amber,
                    value: _temuSwitch,
                    onChanged: (v) => setState(() => _temuSwitch = v),
                  ),
                ),
              ],
            ),

            // Bento Quick Picks when idle
            if (!_loading && _response == null && _error == null) ...[
              const SizedBox(height: 26),
              Row(
                children: [
                  Text('QUICK SCANS', style: FintechType.microLabel(context)),
                  const Spacer(),
                  Text(
                    '100% On-Device · No AI',
                    style: TextStyle(fontSize: 11.5, color: ft.textTertiary),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              LayoutBuilder(
                builder: (ctx, c) {
                  final cols = c.maxWidth >= 680 ? 3 : 2;
                  final w = (c.maxWidth - (cols - 1) * 10) / cols;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: _quickPicks
                        .map(
                          (pick) => SizedBox(
                            width: w,
                            child: FintechCard(
                              borderRadius: 18,
                              padding: const EdgeInsets.all(14),
                              onTap: () => _runSearch(pick.label),
                              child: Row(
                                children: [
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: ft.surfaceInput,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: ft.hairline),
                                    ),
                                    child: Icon(pick.icon, size: 18, color: ft.emerald),
                                  ),
                                  const SizedBox(width: 11),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          pick.label,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: ft.textPrimary,
                                          ),
                                        ),
                                        Text(
                                          pick.sub,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: ft.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(Icons.arrow_outward_rounded,
                                      size: 15, color: ft.textTertiary),
                                ],
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
            ],

            if (_loading) ...[
              const SizedBox(height: 32),
              FintechCard(
                padding: const EdgeInsets.all(22),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        minHeight: 4,
                        color: ft.emerald,
                        backgroundColor: ft.surfaceInput,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Scanning live prices across 25 Jordan stores...',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        color: ft.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (_error != null) ...[
              const SizedBox(height: 20),
              FintechCard(
                accentColor: ft.rose,
                spotlight: true,
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.error_outline_rounded, color: ft.rose, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _error!,
                        style: TextStyle(color: ft.textPrimary, fontSize: 13.5),
                      ),
                    ),
                  ],
                ),
              ),
            ],

            if (!_loading && _response != null) ...[
              const SizedBox(height: 22),
              if (_response!.jordan != null)
                _buildJordanResults(context, _response!.jordan!),
              if (_response!.temu != null) ...[
                const SizedBox(height: 24),
                _buildTemuResults(context, _response!.temu!),
              ],
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildJordanResults(BuildContext context, JordanSearchResult j) {
    final ft = context.ft;
    final budget = _response?.budgetJod;

    if (j.bestOverall == null) {
      return FintechCard(
        padding: const EdgeInsets.all(24),
        child: Text(
          budget != null
              ? 'No in-stock matches under ${budget.toStringAsFixed(0)} JOD for "${j.query}".'
              : 'No live matches found for "${j.query}".',
          style: TextStyle(color: ft.textSecondary, fontSize: 14),
        ),
      );
    }

    final visibleRows = _showAllResults ? j.results : j.results.take(8).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Best Overall Pick Hero
        CleanBestPickCard(
          deal: j.bestOverall!,
          onTrack: () => _trackQuery(j.query, budget),
        ),

        // 2. 3 Alternatives Bento
        if (j.alternatives.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text('3 ALTERNATIVES', style: FintechType.microLabel(context)),
          const SizedBox(height: 10),
          LayoutBuilder(
            builder: (ctx, c) {
              final cols = c.maxWidth >= 780 ? 3 : 1;
              final w = (c.maxWidth - (cols - 1) * 12) / cols;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: j.alternatives
                    .map(
                      (alt) => SizedBox(
                        width: w,
                        child: CleanDealCard(
                          deal: alt.product,
                          eyebrow: alt.kind,
                          note: alt.reason,
                        ),
                      ),
                    )
                    .toList(),
              );
            },
          ),
        ],

        // 3. Revolut-style All Matches Ticker Table
        if (j.results.length > 1) ...[
          const SizedBox(height: 24),
          Row(
            children: [
              Text(
                'ALL MATCHES (${j.totalMatches})',
                style: FintechType.microLabel(context),
              ),
              const Spacer(),
              Text(
                '${j.storesSucceeded} live stores',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: ft.textTertiary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FintechCard(
            borderRadius: 20,
            child: Column(
              children: [
                for (int i = 0; i < visibleRows.length; i++) ...[
                  if (i > 0) Divider(color: ft.hairline, indent: 16, endIndent: 16),
                  CompactDealRow(deal: visibleRows[i]),
                ],
                if (j.results.length > 8 && !_showAllResults) ...[
                  Divider(color: ft.hairline),
                  SizedBox(
                    width: double.infinity,
                    child: TextButton(
                      onPressed: () => setState(() => _showAllResults = true),
                      child: Text('Show all ${j.results.length} results'),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTemuResults(BuildContext context, TemuSearchResult temu) {
    final ft = context.ft;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('TEMU COMPARISON', style: FintechType.microLabel(context)),
        const SizedBox(height: 10),
        FintechCard(
          spotlight: true,
          accentColor: ft.amber,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  FintechTag(
                    label: 'TEMU LINKS',
                    color: ft.amber,
                    icon: Icons.shopping_bag_outlined,
                  ),
                  const Spacer(),
                  Text(
                    'Jordan Feb 2026 rules',
                    style: TextStyle(fontSize: 11.5, color: ft.textSecondary),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: ft.amber,
                      foregroundColor: Colors.black,
                      minimumSize: const Size(44, 40),
                    ),
                    onPressed: () => openExternalUrl(context, temu.topSellingUrl),
                    icon: const Icon(Icons.arrow_outward_rounded, size: 17),
                    label: const Text('Top Selling'),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(44, 40)),
                    onPressed: () => openExternalUrl(context, temu.priceLowUrl),
                    icon: const Icon(Icons.sort_rounded, size: 17),
                    label: const Text('Lowest Price'),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(44, 40)),
                    onPressed: widget.onJumpToTemuVetter,
                    icon: const Icon(Icons.verified_outlined, size: 17),
                    label: const Text('Vet Listing'),
                  ),
                ],
              ),
            ],
          ),
        ),
        if (temu.results.isNotEmpty) ...[
          const SizedBox(height: 12),
          ...temu.results.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: CleanTemuCard(item: item),
            ),
          ),
        ],
      ],
    );
  }
}

class _FintechSourceSwitch extends StatelessWidget {
  final String label;
  final String subtitle;
  final Color accent;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _FintechSourceSwitch({
    required this.label,
    required this.subtitle,
    required this.accent,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final ft = context.ft;
    final isDark = context.isDark;

    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onChanged(!value);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: value
              ? Color.alphaBlend(accent.withValues(alpha: isDark ? 0.14 : 0.08), ft.surfaceCard)
              : ft.surfaceCard,
          border: Border.all(
            color: value ? accent.withValues(alpha: isDark ? 0.42 : 0.34) : ft.hairline,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: value ? accent : ft.textTertiary.withValues(alpha: 0.4),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: value ? ft.textPrimary : ft.textSecondary,
                    ),
                  ),
                  Text(
                    subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      color: ft.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 34,
              height: 20,
              padding: const EdgeInsets.all(2.5),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                color: value ? accent : ft.surfaceInput,
                border: Border.all(color: value ? Colors.transparent : ft.hairline),
              ),
              child: AnimatedAlign(
                duration: const Duration(milliseconds: 200),
                curve: Curves.easeOutCubic,
                alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                child: Container(
                  width: 15,
                  height: 15,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: value ? Colors.white : ft.textTertiary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
