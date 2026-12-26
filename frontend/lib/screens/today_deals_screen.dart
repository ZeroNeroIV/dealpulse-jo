import 'package:flutter/material.dart';

import '../models/deal_models.dart';
import '../services/api_client.dart';
import '../widgets/deal_cards.dart';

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
      // On first launch with empty local cache, automatically pull initial live deals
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
            MediaQuery.viewInsetsOf(ctx).bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Auto-Tracked Searches',
                style: Theme.of(ctx)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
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
                  IconButton.filled(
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
                    icon: const Icon(Icons.add_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _watchlist
                    .map(
                      (w) => InputChip(
                        label: Text(
                          '${w.query}${w.maxPriceJod != null ? ' ≤ ${w.maxPriceJod!.toStringAsFixed(0)} JOD' : ''}',
                        ),
                        onDeleted: () async {
                          await widget.api.deleteWatchlist(w.id);
                          final updated = await widget.api.getWatchlist();
                          setSheet(() => _watchlist = updated);
                          if (mounted) setState(() {});
                        },
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final sched = _scheduler;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1020),
        child: RefreshIndicator(
          onRefresh: _loadAll,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 36),
            children: [
              // Slim, calm header row with Cadence selector + Trackers + Refresh
              Wrap(
                spacing: 10,
                runSpacing: 10,
                crossAxisAlignment: WrapCrossAlignment.center,
                alignment: WrapAlignment.spaceBetween,
                children: [
                  Text(
                    'Today\'s Deals',
                    style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      PopupMenuButton<String>(
                        tooltip: 'Auto-update frequency',
                        initialValue: sched?.autoRefreshEnabled == false
                            ? 'manual'
                            : (sched?.cadence ?? 'hourly'),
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
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            color: scheme.secondaryContainer,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.schedule_rounded,
                                  size: 16, color: scheme.onSecondaryContainer),
                              const SizedBox(width: 6),
                              Text(
                                sched?.autoRefreshEnabled == false
                                    ? 'Paused'
                                    : _cadenceLabel(sched?.cadence),
                                style: textTheme.labelLarge?.copyWith(
                                  color: scheme.onSecondaryContainer,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Icon(Icons.expand_more_rounded,
                                  size: 18, color: scheme.onSecondaryContainer),
                            ],
                          ),
                        ),
                      ),
                      ActionChip(
                        avatar: const Icon(Icons.radar_rounded, size: 16),
                        label: Text('Trackers (${_watchlist.length})'),
                        onPressed: _openTrackersSheet,
                      ),
                      IconButton.filledTonal(
                        tooltip: 'Refresh now',
                        onPressed: _refreshing ? null : _triggerRefresh,
                        icon: (_refreshing || sched?.isRefreshing == true)
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.refresh_rounded),
                      ),
                    ],
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Single clean filter strip
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final f in const [
                    ('all', 'All'),
                    ('drops', 'Price Drops'),
                    ('new_today', 'New Today'),
                    ('used', 'Used'),
                  ])
                    ChoiceChip(
                      label: Text(f.$2),
                      selected: _filterMode == f.$1,
                      onSelected: (_) {
                        setState(() => _filterMode = f.$1);
                        _loadAll();
                      },
                    ),
                ],
              ),

              const SizedBox(height: 18),

              if (_loading)
                const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                Card(
                  color: scheme.errorContainer,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(_error!, style: TextStyle(color: scheme.onErrorContainer)),
                  ),
                )
              else if (_deals.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      children: [
                        Text(
                          'Updating today\'s live deals...',
                          style: textTheme.titleSmall,
                        ),
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: _triggerRefresh,
                          icon: const Icon(Icons.refresh_rounded, size: 18),
                          label: const Text('Pull latest now'),
                        ),
                      ],
                    ),
                  ),
                )
              else
                LayoutBuilder(
                  builder: (ctx, c) {
                    final cols = c.maxWidth >= 900
                        ? 3
                        : c.maxWidth >= 580
                            ? 2
                            : 1;
                    final w = (c.maxWidth - (cols - 1) * 14) / cols;
                    return Wrap(
                      spacing: 14,
                      runSpacing: 14,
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
