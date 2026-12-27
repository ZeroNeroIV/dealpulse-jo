import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/deal_models.dart';
import '../theme/app_theme.dart';
import 'glass_kit.dart';

Future<void> openExternalUrl(BuildContext context, String rawUrl) async {
  if (rawUrl.trim().isEmpty) return;
  final normalized = rawUrl.startsWith('http') ? rawUrl : 'https://$rawUrl';
  final uri = Uri.tryParse(normalized);
  if (uri == null) return;
  final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Could not open $normalized')),
    );
  }
}

void showDealDetailSheet(BuildContext context, DealProduct deal) {
  showGlassSheet<void>(
    context: context,
    builder: (ctx) {
      final ft = ctx.ft;
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(22, 4, 22, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                FintechTag(
                  label: deal.condition == 'new' ? 'NEW' : 'USED / OPEN-BOX',
                  color: deal.condition == 'new' ? ft.emerald : ft.amber,
                ),
                if (deal.tierLabel != null && deal.tierLabel!.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  FintechTag(
                    label: deal.tierLabel!.toUpperCase(),
                    color: ft.cyan,
                  ),
                ],
                const Spacer(),
                if (deal.isPriceDrop)
                  FintechTag(
                    label: deal.dealBadge ?? 'PRICE DROP',
                    color: ft.emerald,
                    icon: Icons.trending_down_rounded,
                  ),
              ],
            ),
            const SizedBox(height: 14),
            Text(
              deal.title,
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: ft.textPrimary,
                height: 1.3,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  deal.priceJod != null
                      ? '${deal.priceJod!.toStringAsFixed(2)} JOD'
                      : 'Check store price',
                  style: FintechType.price(ctx, size: 28, color: ft.emerald),
                ),
                if (deal.previousPriceJod != null && deal.isPriceDrop) ...[
                  const SizedBox(width: 10),
                  Text(
                    '${deal.previousPriceJod!.toStringAsFixed(0)} JOD',
                    style: FintechType.price(
                      ctx,
                      size: 14,
                      weight: FontWeight.w500,
                      color: ft.textTertiary,
                    ).copyWith(decoration: TextDecoration.lineThrough),
                  ),
                ],
              ],
            ),
            if (deal.specTags.isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: deal.specTags
                    .map(
                      (t) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: ft.surfaceInput,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: ft.hairline),
                        ),
                        child: Text(
                          t,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: ft.textPrimary,
                          ),
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 16),
            FintechCard(
              padding: const EdgeInsets.all(14),
              backgroundColor: ft.surfaceElevated,
              borderRadius: 16,
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: ft.cyanSoft,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.storefront_rounded, size: 20, color: ft.cyan),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          deal.store,
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: ft.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          deal.shopAddress.isNotEmpty
                              ? deal.shopAddress
                              : (deal.storeArea.isNotEmpty ? deal.storeArea : 'Jordan'),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12.5, color: ft.textSecondary),
                        ),
                      ],
                    ),
                  ),
                  if (deal.shopPhone.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    GlassIconButton(
                      icon: Icons.call_rounded,
                      tooltip: 'Call ${deal.shopPhone}',
                      accentColor: ft.emerald,
                      onPressed: () => openExternalUrl(ctx, 'tel:${deal.shopPhone}'),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () {
                  Navigator.pop(ctx);
                  openExternalUrl(context, deal.url);
                },
                icon: const Icon(Icons.arrow_outward_rounded, size: 18),
                label: const Text('Open Store Listing'),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class VerdictBadge extends StatelessWidget {
  final String verdict;
  const VerdictBadge({super.key, required this.verdict});

  @override
  Widget build(BuildContext context) {
    final ft = context.ft;
    final lower = verdict.toLowerCase();
    late final Color accent;
    late final IconData icon;

    if (lower == 'buy') {
      accent = ft.emerald;
      icon = Icons.check_circle_outline_rounded;
    } else if (lower == 'skip') {
      accent = ft.rose;
      icon = Icons.block_rounded;
    } else {
      accent = ft.amber;
      icon = Icons.compare_arrows_rounded;
    }

    return FintechTag(label: verdict.toUpperCase(), color: accent, icon: icon);
  }
}

/// Spotlight Best Overall Pick card — Revolut/Linear glass-accented hero
class CleanBestPickCard extends StatelessWidget {
  final DealProduct deal;
  final VoidCallback? onTrack;

  const CleanBestPickCard({
    super.key,
    required this.deal,
    this.onTrack,
  });

  @override
  Widget build(BuildContext context) {
    final ft = context.ft;

    return FintechCard(
      spotlight: true,
      accentColor: ft.emerald,
      borderRadius: 24,
      padding: const EdgeInsets.all(20),
      onTap: () => showDealDetailSheet(context, deal),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              FintechTag(
                label: 'BEST OVERALL PICK',
                color: ft.emerald,
                icon: Icons.workspace_premium_rounded,
              ),
              const Spacer(),
              if (deal.condition != 'new')
                FintechTag(label: 'USED', color: ft.amber)
              else if (deal.storeArea.isNotEmpty)
                Text(
                  deal.storeArea,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: ft.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            deal.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: ft.textPrimary,
              height: 1.25,
              letterSpacing: -0.35,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                deal.priceJod != null ? deal.priceJod!.toStringAsFixed(0) : '—',
                style: FintechType.price(context, size: 34, color: ft.textPrimary),
              ),
              const SizedBox(width: 6),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  'JOD',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: ft.emerald,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: ft.surfaceElevated,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: ft.hairline),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.storefront_rounded, size: 14, color: ft.cyan),
                    const SizedBox(width: 6),
                    Text(
                      deal.store,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: ft.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (deal.specTags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: deal.specTags
                  .take(4)
                  .map(
                    (tag) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: ft.surfaceInput,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: ft.hairline),
                      ),
                      child: Text(
                        tag,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: ft.textSecondary,
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  onPressed: () => openExternalUrl(context, deal.url),
                  icon: const Icon(Icons.arrow_outward_rounded, size: 17),
                  label: const Text('View Deal'),
                ),
              ),
              if (onTrack != null) ...[
                const SizedBox(width: 10),
                OutlinedButton.icon(
                  onPressed: onTrack,
                  icon: const Icon(Icons.notifications_none_rounded, size: 17),
                  label: const Text('Track'),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

/// Crisp fintech bento deal card used for 3 Alternatives & Today's Live Deals
class CleanDealCard extends StatelessWidget {
  final DealProduct deal;
  final String? eyebrow;
  final String? note;

  const CleanDealCard({
    super.key,
    required this.deal,
    this.eyebrow,
    this.note,
  });

  @override
  Widget build(BuildContext context) {
    final ft = context.ft;
    final topLabel = eyebrow ?? deal.dealBadge;
    final badgeColor = deal.isPriceDrop
        ? ft.emerald
        : (deal.condition != 'new' ? ft.amber : ft.cyan);

    return FintechCard(
      padding: const EdgeInsets.all(16),
      borderRadius: 20,
      onTap: () => showDealDetailSheet(context, deal),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              if (topLabel != null)
                FintechTag(
                  label: topLabel.toUpperCase(),
                  color: badgeColor,
                  icon: deal.isPriceDrop ? Icons.trending_down_rounded : null,
                )
              else
                FintechTag(
                  label: deal.condition == 'new' ? 'NEW' : 'USED',
                  color: deal.condition == 'new' ? ft.textSecondary : ft.amber,
                ),
              const Spacer(),
              if (deal.previousPriceJod != null && deal.isPriceDrop) ...[
                Text(
                  deal.previousPriceJod!.toStringAsFixed(0),
                  style: FintechType.price(
                    context,
                    size: 12.5,
                    weight: FontWeight.w500,
                    color: ft.textTertiary,
                  ).copyWith(decoration: TextDecoration.lineThrough),
                ),
                const SizedBox(width: 6),
              ],
              Text(
                deal.priceJod != null ? '${deal.priceJod!.toStringAsFixed(0)} JOD' : 'N/A',
                style: FintechType.price(context, size: 18, color: ft.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            deal.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
              color: ft.textPrimary,
              height: 1.32,
              letterSpacing: -0.15,
            ),
          ),
          if (note != null && note!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              note!,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: ft.emerald,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.storefront_outlined, size: 13.5, color: ft.textTertiary),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  '${deal.store}${deal.storeArea.isNotEmpty ? ' · ${deal.storeArea}' : ''}',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    color: ft.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              Icon(Icons.arrow_outward_rounded, size: 15, color: ft.textTertiary),
            ],
          ),
        ],
      ),
    );
  }
}

/// Revolut/Linear ticker row for scannable "All Matches"
class CompactDealRow extends StatelessWidget {
  final DealProduct deal;
  const CompactDealRow({super.key, required this.deal});

  @override
  Widget build(BuildContext context) {
    final ft = context.ft;
    return InkWell(
      onTap: () => showDealDetailSheet(context, deal),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    deal.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: ft.textPrimary,
                      letterSpacing: -0.1,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          '${deal.store}${deal.condition != 'new' ? ' · Used' : ''}${deal.specTags.isNotEmpty ? ' · ${deal.specTags.first}' : ''}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            color: ft.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Text(
              deal.priceJod != null ? '${deal.priceJod!.toStringAsFixed(0)} JOD' : 'N/A',
              style: FintechType.price(context, size: 15, color: ft.emerald),
            ),
            const SizedBox(width: 8),
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: () => openExternalUrl(context, deal.url),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Icon(
                  Icons.arrow_outward_rounded,
                  size: 16,
                  color: ft.textTertiary,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Fintech landed-cost breakdown card for vetted Temu items
class CleanTemuCard extends StatelessWidget {
  final TemuVettedItem item;
  final VoidCallback? onDelete;

  const CleanTemuCard({super.key, required this.item, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final ft = context.ft;
    final lower = item.verdict.toLowerCase();
    final accent = lower == 'buy'
        ? ft.emerald
        : (lower == 'skip' ? ft.rose : ft.amber);

    return FintechCard(
      padding: const EdgeInsets.all(18),
      borderRadius: 20,
      accentColor: accent,
      spotlight: lower == 'buy',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              VerdictBadge(verdict: item.verdict),
              const Spacer(),
              Text(
                '${item.estimatedLandedJod.toStringAsFixed(2)} JOD',
                style: FintechType.price(context, size: 20, color: accent),
              ),
              if (onDelete != null) ...[
                const SizedBox(width: 6),
                InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: onDelete,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.close_rounded, size: 18, color: ft.textTertiary),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Text(
            item.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: ft.textPrimary,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          // 3-column mini fintech ledger
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: ft.surfaceElevated,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: ft.hairline),
            ),
            child: Row(
              children: [
                _MiniMetric(
                  label: 'SKU PRICE',
                  value: '${item.realSkuPriceJod.toStringAsFixed(1)} JOD',
                ),
                _MiniDivider(),
                _MiniMetric(
                  label: 'UNIT (${item.packCount}X)',
                  value: '${item.unitPriceJod.toStringAsFixed(2)} JOD',
                ),
                _MiniDivider(),
                _MiniMetric(
                  label: 'LOCAL JO',
                  value: item.localJordanBestJod != null
                      ? '${item.localJordanBestJod!.toStringAsFixed(0)} JOD'
                      : '—',
                ),
              ],
            ),
          ),
          if (item.riskFlags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: ft.roseSoft,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: ft.rose.withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  Icon(Icons.warning_amber_rounded, size: 15, color: ft.rose),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      item.riskFlags.first,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: ft.rose,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (item.url.isNotEmpty) ...[
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => openExternalUrl(context, item.url),
                icon: const Icon(Icons.arrow_outward_rounded, size: 16),
                label: const Text('Open on Temu'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;
  const _MiniMetric({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final ft = context.ft;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.6,
              color: ft.textTertiary,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            value,
            style: FintechType.price(
              context,
              size: 13.5,
              weight: FontWeight.w700,
              color: ft.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 24,
      margin: const EdgeInsets.symmetric(horizontal: 8),
      color: context.ft.hairline,
    );
  }
}
