import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/api/models/part.dart';
import '../../../core/ui/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../application/parts_providers.dart';
import 'part_widgets.dart';
import 'stock_change_sheet.dart';

/// Detailansicht: Bild, Beschreibung, Bestände, Parameter, Anhänge.
class PartDetailScreen extends ConsumerWidget {
  const PartDetailScreen({super.key, required this.partId, this.highlightLotId});

  final int partId;

  /// Nach dem Scan eines Bestands-Etiketts hervorgehoben.
  final int? highlightLotId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(partDetailProvider(partId));

    return Scaffold(
      appBar: AppBar(title: Text(async.value?.name ?? '')),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ListView(padding: const EdgeInsets.all(16), children: [
          ErrorBanner(e),
          TextButton(
            onPressed: () => ref.invalidate(partDetailProvider(partId)),
            child: Text(l.retry),
          ),
        ]),
        data: (part) => RefreshIndicator(
          onRefresh: () => ref.refresh(partDetailProvider(partId).future),
          child: _PartDetailBody(part: part, highlightLotId: highlightLotId),
        ),
      ),
    );
  }
}

class _PartDetailBody extends ConsumerWidget {
  const _PartDetailBody({required this.part, this.highlightLotId});

  final Part part;
  final int? highlightLotId;

  Future<void> _changeStock(
      BuildContext context, WidgetRef ref, PartLot lot, StockChangeMode mode) async {
    final l = AppLocalizations.of(context);
    final updated = await showStockChangeSheet(context, part: part, lot: lot, mode: mode);
    if (updated == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(l.stockChanged(formatAmount(context, updated.amount, part.unit))),
    ));
    try {
      final fresh = await ref.refresh(partDetailProvider(part.id).future);
      // Liste aktualisieren, damit der neue Bestand dort ebenfalls stimmt.
      ref.read(partSearchProvider.notifier).updatePart(fresh);
    } on Object {
      // Fehler zeigt die Detailansicht selbst an.
    }
  }

  Future<void> _open(BuildContext context, WidgetRef ref, Attachment a) async {
    final l = AppLocalizations.of(context);
    final url = ref.read(partDbApiProvider)?.resolveMediaUrl(a.mediaUrl);
    var ok = false;
    if (url != null) {
      try {
        ok = await launchUrl(url, mode: LaunchMode.inAppBrowserView);
      } on Object {
        ok = false;
      }
    }
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(l.openAttachmentFailed)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final datasheet = part.datasheet;

    final details = <(String, String)>[
      if (part.category != null) (l.detailCategory, part.category!.fullPath),
      if (part.manufacturer != null) (l.detailManufacturer, part.manufacturer!.name),
      if (part.manufacturerProductNumber.isNotEmpty) (l.detailMpn, part.manufacturerProductNumber),
      if (part.ipn != null) (l.detailIpn, part.ipn!),
      if (part.footprint != null) (l.detailFootprint, part.footprint!.name),
      if (part.tags.isNotEmpty) (l.detailTags, part.tags),
    ];

    final groups = <String, List<PartParameter>>{};
    for (final p in part.parameters) {
      groups.putIfAbsent(p.group, () => []).add(p);
    }

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        // ---------------------------------------------------- Kopf
        Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PartThumbnail(part: part, size: 112, useFullImage: true),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(part.name, style: theme.textTheme.titleLarge),
                    if (part.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      SelectableText(part.description, style: theme.textTheme.bodyMedium),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      l.inStock(formatAmount(context, part.totalInstock, part.unit)),
                      style: theme.textTheme.titleMedium,
                    ),
                    if (part.isBelowMinimum)
                      Text(
                        l.belowMinimum(formatAmount(context, part.minAmount, part.unit)),
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (datasheet != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: OutlinedButton.icon(
              onPressed: () => _open(context, ref, datasheet),
              icon: const Icon(Icons.picture_as_pdf_outlined),
              label: Text(l.openDatasheet),
            ),
          ),

        // ---------------------------------------------------- Bestand
        _SectionHeader(l.sectionStock),
        if (part.lots.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: InfoBanner(l.noLots),
          ),
        for (final lot in part.lots)
          _LotCard(
            part: part,
            lot: lot,
            highlighted: lot.id == highlightLotId,
            onWithdraw: () => _changeStock(context, ref, lot, StockChangeMode.withdraw),
            onAdd: () => _changeStock(context, ref, lot, StockChangeMode.add),
          ),

        // ---------------------------------------------------- Parameter
        if (part.parameters.isNotEmpty) ...[
          _SectionHeader(l.sectionParameters),
          for (final entry in groups.entries) ...[
            if (entry.key.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(entry.key, style: theme.textTheme.labelLarge),
              ),
            for (final p in entry.value)
              ListTile(
                dense: true,
                title: Text(p.name),
                trailing: ConstrainedBox(
                  constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.5),
                  child: Text(p.formatted,
                      textAlign: TextAlign.end, style: theme.textTheme.bodyMedium),
                ),
              ),
          ],
        ],

        // ---------------------------------------------------- Details
        if (details.isNotEmpty || part.comment.isNotEmpty) ...[
          _SectionHeader(l.sectionDetails),
          for (final (label, value) in details)
            ListTile(
              dense: true,
              title: Text(label),
              subtitle: SelectableText(value),
            ),
          if (part.comment.isNotEmpty)
            ListTile(
              dense: true,
              title: Text(l.detailComment),
              // Part-DB speichert Kommentare als Markdown/HTML; vorerst als Text.
              subtitle: SelectableText(part.comment),
            ),
        ],

        // ---------------------------------------------------- Anhänge
        if (part.attachments.isNotEmpty) ...[
          _SectionHeader(l.sectionAttachments),
          for (final a in part.attachments)
            ListTile(
              leading: Icon(a.isPdf
                  ? Icons.picture_as_pdf_outlined
                  : a.looksLikeImage
                      ? Icons.image_outlined
                      : Icons.attach_file),
              title: Text(a.name),
              subtitle: a.mediaUrl == null ? Text(l.privateAttachment) : null,
              enabled: a.mediaUrl != null,
              trailing: a.mediaUrl == null ? null : const Icon(Icons.open_in_new, size: 18),
              onTap: a.mediaUrl == null ? null : () => _open(context, ref, a),
            ),
        ],
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
        child: Text(title,
            style: Theme.of(context)
                .textTheme
                .titleSmall
                ?.copyWith(color: Theme.of(context).colorScheme.primary)),
      );
}

class _LotCard extends StatelessWidget {
  const _LotCard({
    required this.part,
    required this.lot,
    required this.highlighted,
    required this.onWithdraw,
    required this.onAdd,
  });

  final Part part;
  final PartLot lot;
  final bool highlighted;
  final VoidCallback onWithdraw;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final location = lot.storageLocation;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: highlighted
          ? RoundedRectangleBorder(
              side: BorderSide(color: scheme.primary, width: 2),
              borderRadius: BorderRadius.circular(12))
          : null,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.inventory_2_outlined, color: scheme.primary),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(location?.name ?? l.noStorageLocation,
                          style: theme.textTheme.titleMedium),
                      if (location != null && location.fullPath != location.name)
                        Text(location.fullPath, style: theme.textTheme.bodySmall),
                      if (lot.description.isNotEmpty)
                        Text(lot.description, style: theme.textTheme.bodySmall),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    lot.instockUnknown
                        ? l.amountUnknown
                        : formatAmount(context, lot.amount, part.unit),
                    style: theme.textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            if (lot.needsRefill)
              Padding(
                padding: const EdgeInsets.only(left: 36, top: 4),
                child: Chip(
                  label: Text(l.needsRefill),
                  visualDensity: VisualDensity.compact,
                  avatar: const Icon(Icons.warning_amber, size: 16),
                ),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton.icon(
                  onPressed: lot.instockUnknown || lot.amount <= 0 ? null : onWithdraw,
                  icon: const Icon(Icons.remove_circle_outline),
                  label: Text(l.withdraw),
                ),
                TextButton.icon(
                  onPressed: lot.instockUnknown ? null : onAdd,
                  icon: const Icon(Icons.add_circle_outline),
                  label: Text(l.add),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
