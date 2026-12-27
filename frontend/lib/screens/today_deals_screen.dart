import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/deal_models.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/deal_cards.dart';
import '../widgets/glass_kit.dart';

class TodayDealsScreen extends StatefulWidget {
  final ApiClient api;
  const TodayDealsScreen({super.key, required this.api});

  @override
  State<TodayDealsScreen> createState() => _TodayDealsScreenState();
}

class _TodayDealsScreenState extends State<TodayDealsScreen> {
  SchedulerConfig? _scheduler;
  List<DealProduct> _deals = [];
  List<WatchlistItem> _watchlist = [];
  String _filterMode = 'all';
  bool _loading = true;
  bool _refreshing = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final today = await widget.api.getTodayDeals(filterMode: _filterMode);
      final watch = await widget.api.getWatchlist();
      if (!mounted) return;
      setState(() {
        _scheduler = today.scheduler;
        _deals = today.deals;
        _watchlist = watch;
        _loading = false;
      });
      if (today.deals.isEmpty && _filterMode == 'all' && !_refreshing) {
        _refreshing = true;
        await widget.api.triggerRefresh(wait: true);
        if (!mounted) return;
        final fresh = await widget.api.getTodayDeals(filterMode: _filterMode);
        if (!mounted) return;
        setState(() {
          _scheduler = fresh.scheduler;
          _deals = fresh.deals;
          _refreshing = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _changeSchedule(String cadence) async {
    final isManual = cadence == 'manual';
    try {
      final updated = await widget.api.updateScheduler(
        cadence: cadence,
        autoRefreshEnabled: !isManual,
      );
      if (!mounted) return;
      setState(() => _scheduler = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Auto-updates: ${_cadenceLabel(cadence)}')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _triggerRefresh() async {
    setState(() => _refreshing = true);
    try {
      await widget.api.triggerRefresh(wait: false);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Refreshing live deals...')),
      );
      await Future<void>.delayed(const Duration(seconds: 3));
      await _loadAll();
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  String _cadenceLabel(String? c) {
    switch (c) {
      case 'hourly':
        return 'Hourly';
      case '6h':
        return 'Every 6h';
      case 'daily':
        return 'Daily';
      case 'weekly':
        return 'Weekly';
      case 'manual':
        return 'Paused';
      default:
        return 'Hourly';
    }
  }

  void _openTrackersSheet() {
    final queryCtrl = TextEditingController();
    final budgetCtrl = TextEditingController();

    showGlassSheet<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final ft = ctx.ft;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Auto-Tracked Searches',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: ft.textPrimary,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Refreshes automatically on your selected schedule.',
                  style: TextStyle(fontSize: 12.5, color: ft.textSecondary),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: queryCtrl,
                        decoration: const InputDecoration(hintText: 'e.g. RTX 5070'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 2,
                      child: TextField(
                        controller: budgetCtrl,
                        keyboardType:
                            const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(hintText: 'Max JOD'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      height: 48,
                      width: 48,
                      child: FilledButton(
                        style: FilledButton.styleFrom(padding: EdgeInsets.zero),
                        onPressed: () async {
                          if (queryCtrl.text.trim().isEmpty) return;
                          await widget.api.addWatchlist(
                            query: queryCtrl.text.trim(),
                            maxPriceJod: double.tryParse(budgetCtrl.text.trim()),
                          );
                          queryCtrl.clear();
                          budgetCtrl.clear();
                          final updated = await widget.api.getWatchlist();
                          setSheet(() => _watchlist = updated);
                          if (mounted) setState(() {});
                        },
                        child: const Icon(Icons.add_rounded),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _watchlist
                      .map(
                        (w) => Container(
                          padding: const EdgeInsets.fromLTRB(12, 7, 8, 7),
                          decoration: BoxDecoration(
                            color: ft.surfaceElevated,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: ft.hairline),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${w.query}${w.maxPriceJod != null ? ' ≤ ${w.maxPriceJod!.toStringAsFixed(0)} JOD' : ''}',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: ft.textPrimary,
                                ),
                              ),
                              const SizedBox(width: 6),
                              GestureDetector(
                                onTap: () async {
                                  await widget.api.deleteWatchlist(w.id);
                                  final updated = await widget.api.getWatchlist();
                                  setSheet(() => _watchlist = updated);
                                  if (mounted) setState(() {});
                                },
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 16,
                                  color: ft.textTertiary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ft = context.ft;
    final sched = _scheduler;
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final isPaused = sched?.autoRefreshEnabled == false;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 960),
        child: RefreshIndicator(
          color: ft.emerald,
          edgeOffset: topInset + 72,
          onRefresh: _loadAll,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              20,
              topInset + 74,
              20,
              bottomInset + 112,
            ),
            children: [
              // Live Feed Bento Control Bar
              FintechCard(
                padding: const EdgeInsets.all(16),
                borderRadius: 22,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Today\'s Feed',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: ft.textPrimary,
                                letterSpacing: -0.5,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${_deals.length} live tracked listings',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: ft.textSecondary,
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        GlassIconButton(
                          icon: Icons.refresh_rounded,
                          tooltip: 'Refresh live feed',
                          accentColor: ft.emerald,
                          onPressed: _refreshing ? null : _triggerRefresh,
                          child: (_refreshing || sched?.isRefreshing == true)
                              ? SizedBox(
                                  width: 17,
                                  height: 17,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: ft.emerald,
                                  ),
                                )
                              : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        PopupMenuButton<String>(
                          tooltip: 'Auto-update cadence',
                          initialValue: isPaused ? 'manual' : (sched?.cadence ?? 'hourly'),
                          onSelected: _changeSchedule,
                          itemBuilder: (_) => const [
                            PopupMenuItem(value: 'hourly', child: Text('Hourly (Default)')),
                            PopupMenuItem(value: '6h', child: Text('Every 6 Hours')),
                            PopupMenuItem(value: 'daily', child: Text('Daily')),
                            PopupMenuItem(value: 'weekly', child: Text('Weekly')),
                            PopupMenuDivider(),
                            PopupMenuItem(value: 'manual', child: Text('Pause Auto-Updates')),
                          ],
                          child: Container(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: isPaused ? ft.amberSoft : ft.emeraldSoft,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: (isPaused ? ft.amber : ft.emerald)
                                    .withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.schedule_rounded,
                                  size: 15,
                                  color: isPaused ? ft.amber : ft.emerald,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  isPaused ? 'Paused' : _cadenceLabel(sched?.cadence),
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: isPaused ? ft.amber : ft.emerald,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  size: 16,
                                  color: isPaused ? ft.amber : ft.emerald,
                                ),
                              ],
                            ),
                          ),
                        ),
                        InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: _openTrackersSheet,
                          child: Container(
                            padding:
                                const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            decoration: BoxDecoration(
                              color: ft.surfaceInput,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: ft.hairline),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.radar_rounded, size: 15, color: ft.cyan),
                                const SizedBox(width: 6),
                                Text(
                                  'Trackers · ${_watchlist.length}',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: ft.textPrimary,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // Crisp Linear filter strip
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final f in const [
                      ('all', 'All'),
                      ('drops', 'Price Drops'),
                      ('new_today', 'New Today'),
                      ('used', 'Used'),
                    ]) ...[
                      _FilterPill(
                        label: f.$2,
                        selected: _filterMode == f.$1,
                        onTap: () {
                          HapticFeedback.selectionClick();
                          setState(() => _filterMode = f.$1);
                          _loadAll();
                        },
                      ),
                      const SizedBox(width: 8),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 16),

              if (_loading)
                Padding(
                  padding: const EdgeInsets.all(48),
                  child: Center(
                    child: CircularProgressIndicator(color: ft.emerald, strokeWidth: 2.5),
                  ),
                )
              else if (_error != null)
                FintechCard(
                  accentColor: ft.rose,
                  spotlight: true,
                  padding: const EdgeInsets.all(16),
                  child: Text(_error!, style: TextStyle(color: ft.textPrimary)),
                )
              else if (_deals.isEmpty)
                FintechCard(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    children: [
                      Icon(Icons.bolt_rounded, size: 28, color: ft.emerald),
                      const SizedBox(height: 10),
                      Text(
                        'Pulling today\'s live deals...',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: ft.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _triggerRefresh,
                        icon: const Icon(Icons.refresh_rounded, size: 17),
                        label: const Text('Refresh Now'),
                      ),
                    ],
                  ),
                )
              else
                LayoutBuilder(
                  builder: (ctx, c) {
                    final cols = c.maxWidth >= 880
                        ? 3
                        : c.maxWidth >= 560
                            ? 2
                            : 1;
                    final w = (c.maxWidth - (cols - 1) * 12) / cols;
                    return Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: _deals
                          .map((d) => SizedBox(width: w, child: CleanDealCard(deal: d)))
                          .toList(),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final ft = context.ft;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(999),
          color: selected ? ft.emeraldSoft : ft.surfaceCard,
          border: Border.all(
            color: selected ? ft.emerald.withValues(alpha: 0.4) : ft.hairline,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? ft.emerald : ft.textSecondary,
          ),
        ),
      ),
    );
  }
}
