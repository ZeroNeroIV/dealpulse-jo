import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/deal_models.dart';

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
  final scheme = Theme.of(context).colorScheme;
  final textTheme = Theme.of(context).textTheme;

  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 4, 24, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(deal.title, style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Text(
            deal.priceJod != null ? '${deal.priceJod!.toStringAsFixed(2)} JOD' : 'Check store price',
            style: textTheme.headlineSmall?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w800,
            ),
          ),
          if (deal.specTags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: deal.specTags
                  .map(
                    (t) => Chip(
                      label: Text(t, style: textTheme.labelSmall),
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 14),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.storefront_outlined),
            title: Text(deal.store),
            subtitle: Text(
              deal.shopAddress.isNotEmpty ? deal.shopAddress : deal.storeArea,
            ),
            trailing: deal.shopPhone.isNotEmpty
                ? IconButton(
                    tooltip: 'Call ${deal.shopPhone}',
                    onPressed: () => openExternalUrl(ctx, 'tel:${deal.shopPhone}'),
                    icon: const Icon(Icons.call_rounded),
                  )
                : null,
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () {
                Navigator.pop(ctx);
                openExternalUrl(context, deal.url);
              },
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text('Open Listing'),
            ),
          ),
        ],
      ),
    ),
  );
}

class VerdictBadge extends StatelessWidget {
  final String verdict;
  const VerdictBadge({super.key, required this.verdict});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final lower = verdict.toLowerCase();
    late final Color bg;
    late final Color fg;

    if (lower == 'buy') {
      bg = scheme.primaryContainer;
      fg = scheme.onPrimaryContainer;
    } else if (lower == 'skip') {
      bg = scheme.errorContainer;
      fg = scheme.onErrorContainer;
    } else {
      bg = scheme.tertiaryContainer;
      fg = scheme.onTertiaryContainer;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        verdict,
        style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 12),
      ),
    );
  }
}

/// Calm, spacious Hero Card for the #1 Best Pick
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
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      color: scheme.primaryContainer.withValues(alpha: 0.48),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => showDealDetailSheet(context, deal),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.workspace_premium_rounded, size: 18, color: scheme.primary),
                  const SizedBox(width: 6),
                  Text(
                    'Best Overall Pick',
                    style: textTheme.labelLarge?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  if (deal.condition != 'new')
                    Text(
                      'Used / Open-Box',
                      style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                deal.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    deal.priceJod != null
                        ? '${deal.priceJod!.toStringAsFixed(0)} JOD'
                        : 'Check price',
                    style: textTheme.headlineMedium?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      '${deal.store}${deal.storeArea.isNotEmpty ? ' · ${deal.storeArea}' : ''}',
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              if (deal.specTags.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  deal.specTags.take(3).join('  ·  '),
                  style: textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  FilledButton(
                    onPressed: () => openExternalUrl(context, deal.url),
                    child: const Text('View Deal'),
                  ),
                  const SizedBox(width: 8),
                  if (onTrack != null)
                    TextButton.icon(
                      onPressed: onTrack,
                      icon: const Icon(Icons.notifications_none_rounded, size: 18),
                      label: const Text('Track'),
                    ),
                  const Spacer(),
                  IconButton(
                    tooltip: 'Store details',
                    onPressed: () => showDealDetailSheet(context, deal),
                    icon: const Icon(Icons.info_outline_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Minimal, airy deal tile used for Alternatives & Today's Live Deals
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
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final topLabel = eyebrow ?? deal.dealBadge;

    return Card(
      color: scheme.surfaceContainerLow,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () => showDealDetailSheet(context, deal),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  if (topLabel != null)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: deal.isPriceDrop
                            ? scheme.tertiaryContainer
                            : scheme.secondaryContainer,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        topLabel,
                        style: textTheme.labelSmall?.copyWith(
                          color: deal.isPriceDrop
                              ? scheme.onTertiaryContainer
                              : scheme.onSecondaryContainer,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    )
                  else
                    Text(
                      deal.condition == 'new' ? 'New' : 'Used',
                      style: textTheme.labelSmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  const Spacer(),
                  if (deal.previousPriceJod != null && deal.isPriceDrop) ...[
                    Text(
                      deal.previousPriceJod!.toStringAsFixed(0),
                      style: textTheme.labelMedium?.copyWith(
                        decoration: TextDecoration.lineThrough,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    deal.priceJod != null
                        ? '${deal.priceJod!.toStringAsFixed(0)} JOD'
                        : 'N/A',
                    style: textTheme.titleMedium?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                deal.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                  height: 1.3,
                ),
              ),
              if (note != null && note!.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  note!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textTheme.bodySmall?.copyWith(color: scheme.primary),
                ),
              ],
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${deal.store}${deal.storeArea.isNotEmpty ? ' · ${deal.storeArea}' : ''}',
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                  ),
                  Icon(Icons.arrow_outward_rounded,
                      size: 16, color: scheme.onSurfaceVariant),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact list row for scanning full search results without visual clutter
class CompactDealRow extends StatelessWidget {
  final DealProduct deal;
  const CompactDealRow({super.key, required this.deal});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      onTap: () => showDealDetailSheet(context, deal),
      title: Text(
        deal.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(
        '${deal.store}${deal.condition != 'new' ? ' · Used' : ''}${deal.specTags.isNotEmpty ? ' · ${deal.specTags.first}' : ''}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            deal.priceJod != null ? '${deal.priceJod!.toStringAsFixed(0)} JOD' : 'N/A',
            style: textTheme.titleSmall?.copyWith(
              color: scheme.primary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            tooltip: 'Open store',
            onPressed: () => openExternalUrl(context, deal.url),
            icon: const Icon(Icons.open_in_new_rounded, size: 18),
          ),
        ],
      ),
    );
  }
}

class CleanTemuCard extends StatelessWidget {
  final TemuVettedItem item;
  final VoidCallback? onDelete;

  const CleanTemuCard({super.key, required this.item, this.onDelete});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      color: scheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                VerdictBadge(verdict: item.verdict),
                const SizedBox(width: 10),
                Text(
                  'Landed ${item.estimatedLandedJod.toStringAsFixed(1)} JOD',
                  style: textTheme.titleSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                if (onDelete != null)
                  IconButton(
                    tooltip: 'Remove',
                    onPressed: onDelete,
                    icon: const Icon(Icons.close_rounded, size: 18),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              item.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 4),
            Text(
              'SKU ${item.realSkuPriceJod.toStringAsFixed(1)} JOD  ·  ${item.unitPriceJod.toStringAsFixed(2)} JOD/unit (${item.packCount}x)${item.localJordanBestJod != null ? '  ·  Local ${item.localJordanBestJod!.toStringAsFixed(0)} JOD' : ''}',
              style: textTheme.bodySmall?.copyWith(color: scheme.onSurfaceVariant),
            ),
            if (item.riskFlags.isNotEmpty) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(Icons.warning_amber_rounded, size: 15, color: scheme.error),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      item.riskFlags.first,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: textTheme.bodySmall?.copyWith(color: scheme.error),
                    ),
                  ),
                ],
              ),
            ],
            if (item.url.isNotEmpty) ...[
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => openExternalUrl(context, item.url),
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: const Text('Open on Temu'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
