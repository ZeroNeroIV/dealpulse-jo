import 'package:flutter/material.dart';

import '../models/deal_models.dart';
import '../services/api_client.dart';
import '../widgets/deal_cards.dart';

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

  static const _quickPicks = ['GPU', 'Monitor', 'Laptop', 'SSD', 'Phone', 'PS5'];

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
    if (c == 'new') return 'New only';
    if (c == 'used/refurbished') return 'Used only';
    return 'All conditions';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isWide = MediaQuery.sizeOf(context).width >= 720;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 920),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 40),
          children: [
            // Minimal Search + Budget Bar
            if (isWide)
              Row(
                children: [
                  Expanded(flex: 5, child: _buildQueryInput()),
                  const SizedBox(width: 10),
                  SizedBox(width: 150, child: _buildBudgetInput()),
                  const SizedBox(width: 10),
                  FilledButton(
                    onPressed: _loading ? null : () => _runSearch(),
                    child: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Search'),
                  ),
                ],
              )
            else
              Column(
                children: [
                  _buildQueryInput(),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(child: _buildBudgetInput()),
                      const SizedBox(width: 10),
                      FilledButton(
                        onPressed: _loading ? null : () => _runSearch(),
                        child: _loading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Text('Search'),
                      ),
                    ],
                  ),
                ],
              ),

            const SizedBox(height: 14),

            // Clean inline row: Two Source Switches + subtle Condition menu
            Wrap(
              spacing: 10,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                _CompactSourceToggle(
                  label: 'Jordan Tech',
                  icon: Icons.storefront_outlined,
                  value: _jordanSwitch,
                  onChanged: (v) => setState(() => _jordanSwitch = v),
                ),
                _CompactSourceToggle(
                  label: 'Temu',
                  icon: Icons.shopping_bag_outlined,
                  value: _temuSwitch,
                  onChanged: (v) => setState(() => _temuSwitch = v),
                ),
                PopupMenuButton<String>(
                  initialValue: _condition,
                  onSelected: (v) => setState(() => _condition = v),
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'any', child: Text('All conditions')),
                    PopupMenuItem(value: 'new', child: Text('New only')),
                    PopupMenuItem(
                        value: 'used/refurbished', child: Text('Used / Open-Box')),
                  ],
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_conditionLabel(_condition), style: textTheme.labelLarge),
                        const SizedBox(width: 4),
                        const Icon(Icons.expand_more_rounded, size: 18),
                      ],
                    ),
                  ),
                ),
              ],
            ),

            // Clean quick picks only when idle
            if (!_loading && _response == null && _error == null) ...[
              const SizedBox(height: 28),
              Text(
                'Popular searches',
                style: textTheme.labelLarge?.copyWith(color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _quickPicks
                    .map(
                      (q) => ActionChip(
                        label: Text(q),
                        onPressed: () => _runSearch(q),
                      ),
                    )
                    .toList(),
              ),
            ],

            if (_loading) ...[
              const SizedBox(height: 36),
              const LinearProgressIndicator(),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  'Checking live prices across Jordan...',
                  style: textTheme.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
                ),
              ),
            ],

            if (_error != null) ...[
              const SizedBox(height: 20),
              Card(
                color: scheme.errorContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(_error!, style: TextStyle(color: scheme.onErrorContainer)),
                ),
              ),
            ],

            if (!_loading && _response != null) ...[
              const SizedBox(height: 24),
              if (_response!.jordan != null) _buildJordanResults(context, _response!.jordan!),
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

  Widget _buildQueryInput() {
    return TextField(
      controller: _queryCtrl,
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => _runSearch(),
      decoration: const InputDecoration(
        hintText: 'Search GPU, RTX 5070, Monitor, SSD...',
        prefixIcon: Icon(Icons.search_rounded),
      ),
    );
  }

  Widget _buildBudgetInput() {
    return TextField(
      controller: _budgetCtrl,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      textInputAction: TextInputAction.search,
      onSubmitted: (_) => _runSearch(),
      decoration: const InputDecoration(
        hintText: 'Max JOD',
        suffixText: 'JOD',
      ),
    );
  }

  Widget _buildJordanResults(BuildContext context, JordanSearchResult j) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final budget = _response?.budgetJod;

    if (j.bestOverall == null) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            budget != null
                ? 'No in-stock matches under ${budget.toStringAsFixed(0)} JOD for "${j.query}".'
                : 'No live matches found for "${j.query}".',
          ),
        ),
      );
    }

    final visibleRows = _showAllResults ? j.results : j.results.take(8).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Best Overall Pick
        CleanBestPickCard(
          deal: j.bestOverall!,
          onTrack: () => _trackQuery(j.query, budget),
        ),

        // 2. 3 Alternatives
        if (j.alternatives.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(
            '3 Alternatives',
            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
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

        // 3. Compact scannable list of all matches
        if (j.results.length > 1) ...[
          const SizedBox(height: 24),
          Row(
            children: [
              Text(
                'All Matches (${j.totalMatches})',
                style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              Text(
                '${j.storesSucceeded} live stores',
                style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Card(
            color: scheme.surfaceContainerLow,
            child: Column(
              children: [
                for (int i = 0; i < visibleRows.length; i++) ...[
                  if (i > 0) const Divider(indent: 16, endIndent: 16),
                  CompactDealRow(deal: visibleRows[i]),
                ],
                if (j.results.length > 8 && !_showAllResults)
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: TextButton(
                      onPressed: () => setState(() => _showAllResults = true),
                      child: Text('Show all ${j.results.length} results'),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTemuResults(BuildContext context, TemuSearchResult temu) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Temu',
          style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 10),
        Card(
          color: scheme.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                FilledButton.tonalIcon(
                  onPressed: () => openExternalUrl(context, temu.topSellingUrl),
                  icon: const Icon(Icons.open_in_new_rounded, size: 18),
                  label: const Text('Browse on Temu'),
                ),
                OutlinedButton.icon(
                  onPressed: () => openExternalUrl(context, temu.priceLowUrl),
                  icon: const Icon(Icons.sort_rounded, size: 18),
                  label: const Text('Lowest Price'),
                ),
                TextButton.icon(
                  onPressed: widget.onJumpToTemuVetter,
                  icon: const Icon(Icons.fact_check_outlined, size: 18),
                  label: const Text('Vet a Listing'),
                ),
              ],
            ),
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

class _CompactSourceToggle extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _CompactSourceToggle({
    required this.label,
    required this.icon,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: value ? scheme.secondaryContainer : scheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => onChanged(!value),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 6, 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 18,
                color: value ? scheme.onSecondaryContainer : scheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: value ? scheme.onSecondaryContainer : scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
              ),
              const SizedBox(width: 4),
              Transform.scale(
                scale: 0.78,
                child: Switch(
                  value: value,
                  onChanged: onChanged,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
