import 'package:flutter/material.dart';

import '../models/deal_models.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/deal_cards.dart';
import '../widgets/glass_kit.dart';

class TemuVetterScreen extends StatefulWidget {
  final ApiClient api;
  const TemuVetterScreen({super.key, required this.api});

  @override
  State<TemuVetterScreen> createState() => _TemuVetterScreenState();
}

class _TemuVetterScreenState extends State<TemuVetterScreen> {
  bool _pasteMode = false;

  final _titleCtrl = TextEditingController();
  final _gridPriceCtrl = TextEditingController();
  final _realPriceCtrl = TextEditingController();
  final _packCtrl = TextEditingController();
  final _ratingCtrl = TextEditingController();
  final _soldCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();
  final _budgetCtrl = TextEditingController();
  final _pasteCtrl = TextEditingController();

  String _currency = 'JOD';
  bool _dutiesBundled = false;
  bool _compareLocal = true;
  bool _submitting = false;

  TemuVettedItem? _latestResult;
  DealProduct? _latestLocal;
  List<TemuVettedItem> _board = [];

  @override
  void initState() {
    super.initState();
    _loadBoard();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _gridPriceCtrl.dispose();
    _realPriceCtrl.dispose();
    _packCtrl.dispose();
    _ratingCtrl.dispose();
    _soldCtrl.dispose();
    _urlCtrl.dispose();
    _budgetCtrl.dispose();
    _pasteCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadBoard() async {
    try {
      final items = await widget.api.getTemuVetted();
      if (mounted) setState(() => _board = items);
    } catch (_) {}
  }

  Future<void> _submitSingle() async {
    final title = _titleCtrl.text.trim();
    final price = double.tryParse(_gridPriceCtrl.text.trim());
    if (title.length < 3 || price == null || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a listing title and price')),
      );
      return;
    }

    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    try {
      final res = await widget.api.vetTemuListing(
        title: title,
        shownPrice: price,
        realSkuPrice: double.tryParse(_realPriceCtrl.text.trim()),
        currency: _currency,
        packCount: int.tryParse(_packCtrl.text.trim()),
        rating: double.tryParse(_ratingCtrl.text.trim()),
        soldCount: int.tryParse(_soldCtrl.text.trim()),
        url: _urlCtrl.text.trim(),
        dutiesBundled: _dutiesBundled,
        budgetJod: double.tryParse(_budgetCtrl.text.trim()),
        compareLocalJordan: _compareLocal,
      );
      if (!mounted) return;
      setState(() {
        _latestResult = res.vetted;
        _latestLocal = res.localMatch;
        _submitting = false;
      });
      await _loadBoard();
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> _submitPaste() async {
    if (_pasteCtrl.text.trim().length < 4) return;
    FocusScope.of(context).unfocus();
    setState(() => _submitting = true);
    try {
      final items = await widget.api.parseTemuPaste(
        rawText: _pasteCtrl.text.trim(),
        currency: _currency,
        budgetJod: double.tryParse(_budgetCtrl.text.trim()),
        compareLocalJordan: _compareLocal,
      );
      if (!mounted) return;
      setState(() {
        _submitting = false;
        if (items.isNotEmpty) _latestResult = items.first;
      });
      await _loadBoard();
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ft = context.ft;
    final topInset = MediaQuery.paddingOf(context).top;
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 780),
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            20,
            topInset + 74,
            20,
            bottomInset + 112,
          ),
          children: [
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Temu Vet',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: ft.textPrimary,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Bait check & Jordan landed-cost math',
                      style: TextStyle(fontSize: 12.5, color: ft.textSecondary),
                    ),
                  ],
                ),
                const Spacer(),
                FintechSegmented<bool>(
                  items: const [
                    (false, 'Single'),
                    (true, 'Bulk'),
                  ],
                  value: _pasteMode,
                  onChanged: (v) => setState(() => _pasteMode = v),
                ),
              ],
            ),
            const SizedBox(height: 16),

            FintechCard(
              padding: const EdgeInsets.all(18),
              borderRadius: 22,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (!_pasteMode) ...[
                    TextField(
                      controller: _titleCtrl,
                      decoration: const InputDecoration(
                        hintText: 'Temu item title (e.g. 65W GaN Charger 2-Pack)',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _gridPriceCtrl,
                            keyboardType:
                                const TextInputType.numberWithOptions(decimal: true),
                            style: FintechType.price(context, size: 15),
                            decoration: InputDecoration(
                              hintText: 'Shown price',
                              suffixText: _currency,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FintechSegmented<String>(
                          items: const [
                            ('JOD', 'JOD'),
                            ('USD', 'USD'),
                          ],
                          value: _currency,
                          onChanged: (v) => setState(() => _currency = v),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Theme(
                      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
                      child: ExpansionTile(
                        tilePadding: EdgeInsets.zero,
                        iconColor: ft.textSecondary,
                        collapsedIconColor: ft.textSecondary,
                        title: Text(
                          'Optional SKU details (real price, pack, rating, link)',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: ft.textSecondary,
                          ),
                        ),
                        children: [
                          const SizedBox(height: 6),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _realPriceCtrl,
                                  keyboardType: const TextInputType.numberWithOptions(
                                      decimal: true),
                                  decoration: InputDecoration(
                                    hintText: 'Selected SKU price',
                                    suffixText: _currency,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _packCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration:
                                      const InputDecoration(hintText: 'Pack count'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _ratingCtrl,
                                  keyboardType: const TextInputType.numberWithOptions(
                                      decimal: true),
                                  decoration:
                                      const InputDecoration(hintText: 'Rating 4.8'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _soldCtrl,
                                  keyboardType: TextInputType.number,
                                  decoration:
                                      const InputDecoration(hintText: 'Sold count'),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _budgetCtrl,
                                  keyboardType: const TextInputType.numberWithOptions(
                                      decimal: true),
                                  decoration:
                                      const InputDecoration(hintText: 'Budget JOD'),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          TextField(
                            controller: _urlCtrl,
                            decoration:
                                const InputDecoration(hintText: 'Temu link (optional)'),
                          ),
                          const SizedBox(height: 4),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              'Tax already bundled at checkout',
                              style: TextStyle(fontSize: 13.5, color: ft.textPrimary),
                            ),
                            value: _dutiesBundled,
                            onChanged: (v) => setState(() => _dutiesBundled = v),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    TextField(
                      controller: _pasteCtrl,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText:
                            'Paste lines copied from Temu:\nTitle | 8.50 JOD | 4.8 | 2K+ sold | https://temu.com/...',
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  Divider(color: ft.hairline),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Compare with live Jordan stores',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: ft.textPrimary,
                      ),
                    ),
                    value: _compareLocal,
                    onChanged: (v) => setState(() => _compareLocal = v),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: _submitting
                          ? null
                          : (_pasteMode ? _submitPaste : _submitSingle),
                      child: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(_pasteMode
                              ? 'Check Pasted Items'
                              : 'Calculate Landed Cost & Vet'),
                    ),
                  ),
                ],
              ),
            ),

            if (_latestResult != null) ...[
              const SizedBox(height: 22),
              Text('LATEST VERDICT', style: FintechType.microLabel(context)),
              const SizedBox(height: 10),
              CleanTemuCard(item: _latestResult!),
              if (_latestLocal != null) ...[
                const SizedBox(height: 10),
                CleanDealCard(
                  deal: _latestLocal!,
                  eyebrow: 'Local Jordan Alternative',
                ),
              ],
            ],

            if (_board.isNotEmpty) ...[
              const SizedBox(height: 26),
              Text(
                'SAVED CHECKS (${_board.length})',
                style: FintechType.microLabel(context),
              ),
              const SizedBox(height: 10),
              ..._board.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: CleanTemuCard(
                    item: item,
                    onDelete: item.id == null
                        ? null
                        : () async {
                            await widget.api.deleteTemuVetted(item.id!);
                            await _loadBoard();
                          },
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
