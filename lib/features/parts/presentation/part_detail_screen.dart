import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/api/models/part.dart';
import '../../../core/ui/document_viewer.dart';
import '../../../core/ui/failure_messages.dart';
import '../../../core/ui/image_viewer.dart';
import '../../../core/ui/linkified_text.dart';
import '../../../core/util/safe_url.dart';
import '../../../l10n/app_localizations.dart';
import '../application/parts_providers.dart';
import '../data/parts_repository.dart';
import 'part_widgets.dart';
import 'move_stock_sheet.dart';
import 'new_lot_sheet.dart';
import '../application/part_creation_providers.dart';
import 'photo_picker.dart';
import 'stock_change_sheet.dart';

/// Detailansicht: Bild, Status, Bestände, Parameter, Einkauf, Details,
/// Kommentar, Anhänge.
class PartDetailScreen extends ConsumerWidget {
  const PartDetailScreen({
    super.key,
    required this.partId,
    this.highlightLotId,
  });

  final int partId;

  /// Nach dem Scan eines Bestands-Etiketts hervorgehoben.
  final int? highlightLotId;

  Future<void> _addPhoto(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final photo = await pickPhoto(context);
    if (photo == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const SizedBox.square(
              dimension: 16,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            Text(l.photoAdd),
          ],
        ),
        duration: const Duration(minutes: 1),
      ),
    );
    try {
      await ref.read(partCreationRepositoryProvider).uploadPhoto(partId, photo);
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l.photoUploaded)));
      final fresh = await ref.refresh(partDetailProvider(partId).future);
      ref.read(partSearchProvider.notifier).updatePart(fresh);
    } on Object catch (e) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(creationErrorText(l, e))));
    }
  }

  /// Bauteil in Part-DB löschen (mit Bestätigung).
  Future<void> _deletePart(
    BuildContext context,
    WidgetRef ref,
    Part part,
  ) async {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final stock = part.lots.isEmpty
        ? null
        : formatAmount(context, part.totalInstock, part.unit);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(Icons.delete_forever_outlined, color: scheme.error),
        title: Text(l.partDeleteConfirmTitle),
        content: Text(
          [
            l.partDeleteConfirmBody(part.name),
            if (stock != null)
              l.partDeleteConfirmStock(part.lots.length, stock),
          ].join('\n\n'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancelButton),
          ),
          FilledButton(
            key: const Key('part.delete.confirm'),
            style: FilledButton.styleFrom(
              backgroundColor: scheme.error,
              foregroundColor: scheme.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.partDelete),
          ),
        ],
      ),
    );
    if (!(ok ?? false) || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    try {
      await ref.read(partsRepositoryProvider).deletePart(part.id);
      ref.read(partSearchProvider.notifier).removePart(part.id);
      messenger.showSnackBar(SnackBar(content: Text(l.partDeleted(part.name))));
      if (router.canPop()) {
        router.pop();
      } else {
        router.go('/parts');
      }
    } on Object catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            e is ForbiddenFailure
                ? l.errorPartDeleteForbidden
                : [failureMessage(l, e), ?failureDetail(e)].join('\n'),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(partDetailProvider(partId));
    final api = ref.watch(partDbApiProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(async.value?.name ?? ''),
        actions: [
          if (api != null && !ref.watch(isDemoProvider))
            IconButton(
              tooltip: l.openInPartDb,
              icon: const Icon(Icons.open_in_browser),
              onPressed: () => openExternal(context, api.webUrlForPart(partId)),
            ),
          if (async.value != null)
            PopupMenuButton<VoidCallback>(
              key: const Key('part.more'),
              tooltip: l.moreActions,
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: () => _addPhoto(context, ref),
                  child: ListTile(
                    leading: const Icon(Icons.add_a_photo_outlined),
                    title: Text(l.photoAdd),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
                const PopupMenuDivider(),
                PopupMenuItem(
                  key: const Key('part.delete'),
                  value: () => _deletePart(context, ref, async.value!),
                  child: ListTile(
                    leading: Icon(
                      Icons.delete_forever_outlined,
                      color: Theme.of(context).colorScheme.error,
                    ),
                    title: Text(
                      l.partDelete,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
        ],
      ),
      body: async.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ErrorBanner(e),
            TextButton(
              onPressed: () => ref.invalidate(partDetailProvider(partId)),
              child: Text(l.retry),
            ),
          ],
        ),
        data: (part) => RefreshIndicator(
          onRefresh: () => ref.refresh(partDetailProvider(partId).future),
          child: _PartDetailBody(part: part, highlightLotId: highlightLotId),
        ),
      ),
    );
  }
}

/// Öffnet eine URL; zeigt bei Fehler eine Meldung.
Future<void> openExternal(
  BuildContext context,
  Uri? url, {
  LaunchMode mode = LaunchMode.externalApplication,
}) async {
  final l = AppLocalizations.of(context);
  var ok = false;
  url = safeWebUri(url);
  if (url != null) {
    try {
      ok = await launchUrl(url, mode: mode);
    } on Object {
      ok = false;
    }
  }
  if (!ok && context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l.openAttachmentFailed)));
  }
}

class _PartDetailBody extends ConsumerWidget {
  const _PartDetailBody({required this.part, this.highlightLotId});

  final Part part;
  final int? highlightLotId;

  Future<void> _changeStock(
    BuildContext context,
    WidgetRef ref,
    PartLot lot,
    StockChangeMode mode,
  ) async {
    final l = AppLocalizations.of(context);
    final updated = await showStockChangeSheet(
      context,
      part: part,
      lot: lot,
      mode: mode,
    );
    if (updated == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l.stockChanged(formatAmount(context, updated.amount, part.unit)),
        ),
      ),
    );
    await _refresh(ref);
    if (context.mounted) await _offerRemoveIfEmpty(context, ref, lot.id);
  }

  Future<void> _newLot(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final lot = await showNewLotSheet(context, part: part);
    if (lot == null || !context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l.newLotCreated)));
    await _refresh(ref);
  }

  Future<void> _move(BuildContext context, WidgetRef ref, PartLot lot) async {
    final l = AppLocalizations.of(context);
    final target = await showMoveStockSheet(context, part: part, lot: lot);
    if (target == null || !context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(l.moveDone(target.fullPath))));
    await _refresh(ref);
    // Nach dem Umlagern der ganzen Menge bleibt die Quelle leer zurück.
    if (context.mounted) await _offerRemoveIfEmpty(context, ref, lot.id);
  }

  /// Ist der Bestand [lotId] nach einer Änderung leer, direkt anbieten, ihn
  /// zu entfernen (Lagerort wird wieder frei).
  Future<void> _offerRemoveIfEmpty(
    BuildContext context,
    WidgetRef ref,
    int lotId,
  ) async {
    final lot = ref
        .read(partDetailProvider(part.id))
        .value
        ?.lots
        .where((l) => l.id == lotId)
        .firstOrNull;
    if (lot == null || lot.instockUnknown || lot.amount != 0) return;
    await _deleteLot(context, ref, lot, nowEmpty: true);
  }

  /// Leeren Bestand aus dem Bauteil entfernen (Lagerort bleibt bestehen).
  Future<void> _deleteLot(
    BuildContext context,
    WidgetRef ref,
    PartLot lot, {
    bool nowEmpty = false,
  }) async {
    final l = AppLocalizations.of(context);
    final location = lot.storageLocation?.fullPath ?? l.noStorageLocation;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(nowEmpty ? l.lotNowEmptyTitle : l.lotDeleteConfirmTitle),
        content: Text(l.lotDeleteConfirmBody(location)),
        actions: [
          TextButton(
            key: const Key('lot.delete.cancel'),
            onPressed: () => Navigator.pop(context, false),
            child: Text(nowEmpty ? l.lotKeep : l.cancelButton),
          ),
          FilledButton(
            key: const Key('lot.delete.confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.lotDelete),
          ),
        ],
      ),
    );
    if (!(ok ?? false) || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(partsRepositoryProvider).deleteEmptyLot(lot.id);
      messenger.showSnackBar(SnackBar(content: Text(l.lotDeleted(location))));
    } on Object catch (e) {
      final text = switch (e) {
        StockChangeException(
          error: StockChangeError.notEmpty,
          :final available,
        ) =>
          context.mounted
              ? l.errorLotNotEmpty(
                  formatAmount(context, available ?? 0, part.unit),
                )
              : l.errorUnknown,
        StockChangeException(error: StockChangeError.amountUnknown) =>
          l.errorStockUnknown,
        ForbiddenFailure() => l.errorLotDeleteForbidden,
        _ => failureMessage(l, e),
      };
      messenger.showSnackBar(SnackBar(content: Text(text)));
    }
    await _refresh(ref);
  }

  /// Lädt das Bauteil neu und aktualisiert auch die Trefferliste, damit der
  /// neue Bestand dort ebenfalls stimmt.
  Future<void> _refresh(WidgetRef ref) async {
    try {
      final fresh = await ref.refresh(partDetailProvider(part.id).future);
      ref.read(partSearchProvider.notifier).updatePart(fresh);
    } on Object {
      // Fehler zeigt die Detailansicht selbst an.
    }
  }

  void _showCategory(BuildContext context, WidgetRef ref, EntityRef category) {
    ref.read(partSearchProvider.notifier).showCategory(category);
    context.go('/parts');
  }

  void _showLocation(BuildContext context, WidgetRef ref, EntityRef location) {
    ref.read(partSearchProvider.notifier).showStorageLocation(location);
    context.go('/parts');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final date = DateFormat.yMd(locale);
    final dateTime = DateFormat.yMd(locale).add_Hm();
    final manufacturerUrl = part.manufacturerProductUrl;
    final baseCurrency = ref.watch(partDbInfoProvider).value?.baseCurrency;

    final groups = <String, List<PartParameter>>{};
    for (final p in part.parameters) {
      groups.putIfAbsent(p.group, () => []).add(p);
    }

    final source = part.providerReference;
    final details = <_Detail>[
      if (part.category != null)
        _Detail(
          l.detailCategory,
          part.category!.fullPath,
          onTap: () => _showCategory(context, ref, part.category!),
          tooltip: l.showPartsInCategory,
        ),
      if (part.manufacturer != null)
        _Detail(l.detailManufacturer, part.manufacturer!.name),
      if (part.manufacturerProductNumber.isNotEmpty)
        _Detail(l.detailMpn, part.manufacturerProductNumber, copyable: true),
      if (part.ipn != null) _Detail(l.detailIpn, part.ipn!, copyable: true),
      if (part.gtin != null) _Detail(l.detailGtin, part.gtin!, copyable: true),
      if (part.footprint != null)
        _Detail(l.detailFootprint, part.footprint!.fullPath),
      if (part.mass != null && part.mass! > 0)
        _Detail(
          l.detailMass,
          '${NumberFormat.decimalPattern(locale).format(part.mass)} g',
        ),
      if (part.unit != null)
        _Detail(
          l.detailUnit,
          [
            part.unit!.name,
            if (part.unit!.unit != null) '(${part.unit!.unit})',
          ].join(' '),
        ),
      if (part.minAmount > 0)
        _Detail(
          l.detailMinAmount,
          formatAmount(context, part.minAmount, part.unit),
        ),
      if (source != null)
        _Detail(
          l.detailSource,
          [
            [
              _providerName(source.providerKey),
              if (source.providerId != null) source.providerId!,
            ].join(' · '),
            if (source.lastUpdated != null)
              l.sourceUpdated(date.format(source.lastUpdated!.toLocal())),
          ].join('\n'),
          onTap: source.url == null
              ? null
              : () => openExternal(context, Uri.tryParse(source.url!)),
        ),
      _Detail(l.detailId, '${part.id}', copyable: true),
      if (part.addedDate != null)
        _Detail(l.detailAdded, dateTime.format(part.addedDate!.toLocal())),
      if (part.lastModified != null)
        _Detail(
          l.detailModified,
          dateTime.format(part.lastModified!.toLocal()),
        ),
    ];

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
              PartThumbnail(
                part: part,
                size: 112,
                useFullImage: true,
                enlargeOnTap: true,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SelectableText(
                      part.name,
                      style: theme.textTheme.titleLarge,
                    ),
                    if (part.description.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      SelectableText(
                        part.description,
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Text(
                      l.inStock(
                        formatAmount(context, part.totalInstock, part.unit),
                      ),
                      style: theme.textTheme.titleMedium,
                    ),
                    if (part.isBelowMinimum)
                      Text(
                        l.belowMinimum(
                          formatAmount(context, part.minAmount, part.unit),
                        ),
                        style: TextStyle(color: theme.colorScheme.error),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        _StatusChips(part: part),
        if (manufacturerUrl != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 44),
                  ),
                  onPressed: () =>
                      openExternal(context, Uri.tryParse(manufacturerUrl)),
                  icon: const Icon(Icons.factory_outlined),
                  label: Text(l.openManufacturerPage),
                ),
              ],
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
            onWithdraw: () =>
                _changeStock(context, ref, lot, StockChangeMode.withdraw),
            onAdd: () => _changeStock(context, ref, lot, StockChangeMode.add),
            onShowLocation: lot.storageLocation == null
                ? null
                : () => _showLocation(context, ref, lot.storageLocation!),
            extraActions: [
              LotAction(
                Icons.swap_horiz,
                l.move,
                () => _move(context, ref, lot),
                enabled: !lot.instockUnknown && lot.amount > 0,
              ),
              LotAction(
                Icons.delete_outline,
                l.lotDelete,
                () => _deleteLot(context, ref, lot),
                // Nur leere Bestände; der Lagerort selbst bleibt erhalten.
                enabled: !lot.instockUnknown && lot.amount == 0,
              ),
            ],
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: const Key('part.newLot'),
              onPressed: () => _newLot(context, ref),
              icon: const Icon(Icons.add_box_outlined),
              label: Text(l.newLot),
            ),
          ),
        ),

        // ---------------------------------------------------- Parameter
        if (part.parameters.isNotEmpty) ...[
          _SectionHeader(l.sectionParameters),
          for (final entry in groups.entries) ...[
            if (entry.key.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: Text(entry.key, style: theme.textTheme.labelLarge),
              ),
            for (final p in entry.value)
              _KeyValueRow(
                label: p.symbol.isEmpty ? p.name : '${p.name} (${p.symbol})',
                value: p.formatted,
              ),
          ],
        ],

        // ---------------------------------------------------- Einkauf
        if (part.orderDetails.isNotEmpty) ...[
          _SectionHeader(l.sectionPurchase),
          for (final o in part.orderDetails)
            _OrderDetailCard(order: o, baseCurrency: baseCurrency),
        ],

        // ---------------------------------------------------- Details
        _SectionHeader(l.sectionDetails),
        for (final d in details)
          _KeyValueRow(
            label: d.label,
            value: d.value,
            onTap: d.onTap,
            tooltip: d.tooltip,
            copyable: d.copyable,
          ),
        if (part.tagList.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final t in part.tagList)
                  Chip(
                    label: Text(t),
                    avatar: const Icon(Icons.sell_outlined, size: 16),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ),

        // ---------------------------------------------------- Kommentar
        if (part.comment.trim().isNotEmpty) ...[
          _SectionHeader(l.sectionComment),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            // Part-DB speichert Kommentare als Markdown; Links sind antippbar.
            child: LinkifiedText(
              part.comment.trim(),
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],

        // ---------------------------------------------------- Anhänge
        if (part.attachments.isNotEmpty) ...[
          _SectionHeader(l.sectionAttachments),
          for (final a in part.attachments) AttachmentTile(attachment: a),
        ],
      ],
    );
  }

  static String _providerName(String key) => switch (key.toLowerCase()) {
    'mouser' => 'Mouser',
    'digikey' => 'DigiKey',
    'lcsc' => 'LCSC',
    'farnell' => 'Farnell',
    'element14' => 'element14',
    'tme' => 'TME',
    'octopart' => 'Octopart',
    'reichelt' => 'Reichelt',
    'pollin' => 'Pollin',
    'conrad' => 'Conrad',
    _ => key,
  };
}

class _Detail {
  const _Detail(
    this.label,
    this.value, {
    this.onTap,
    this.tooltip,
    this.copyable = false,
  });
  final String label;
  final String value;
  final VoidCallback? onTap;
  final String? tooltip;
  final bool copyable;
}

class _StatusChips extends StatelessWidget {
  const _StatusChips({required this.part});
  final Part part;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final status = part.manufacturingStatus;
    final chips = <Widget>[
      if (part.favorite)
        Chip(
          avatar: Icon(Icons.star, size: 16, color: Colors.amber.shade700),
          label: Text(l.favorite),
          visualDensity: VisualDensity.compact,
        ),
      if (status != null)
        Chip(
          avatar: Icon(
            switch (status) {
              ManufacturingStatus.active => Icons.check_circle_outline,
              ManufacturingStatus.announced => Icons.schedule,
              _ => Icons.warning_amber,
            },
            size: 16,
            color: switch (status) {
              ManufacturingStatus.active => Colors.green,
              ManufacturingStatus.announced => scheme.primary,
              _ => scheme.error,
            },
          ),
          label: Text(switch (status) {
            ManufacturingStatus.announced => l.statusAnnounced,
            ManufacturingStatus.active => l.statusActive,
            ManufacturingStatus.nrfnd => l.statusNrfnd,
            ManufacturingStatus.eol => l.statusEol,
            ManufacturingStatus.discontinued => l.statusDiscontinued,
          }),
          visualDensity: VisualDensity.compact,
        ),
      if (part.customState != null)
        Chip(
          avatar: const Icon(Icons.label_outline, size: 16),
          label: Text(part.customState!.name),
          visualDensity: VisualDensity.compact,
        ),
      if (part.needsReview)
        Chip(
          avatar: Icon(
            Icons.rate_review_outlined,
            size: 16,
            color: scheme.error,
          ),
          label: Text(l.needsReview),
          visualDensity: VisualDensity.compact,
        ),
    ];
    if (chips.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Wrap(spacing: 6, runSpacing: 6, children: chips),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
    child: Text(
      title,
      style: Theme.of(context).textTheme.titleSmall?.copyWith(
        color: Theme.of(context).colorScheme.primary,
      ),
    ),
  );
}

/// Kompakte Zeile "Bezeichnung … Wert". Antippbar (Link/Filter) oder per
/// langem Druck kopierbar.
class _KeyValueRow extends StatelessWidget {
  const _KeyValueRow({
    required this.label,
    required this.value,
    this.onTap,
    this.tooltip,
    this.copyable = false,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;
  final String? tooltip;
  final bool copyable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final row = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              value,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: onTap != null ? theme.colorScheme.primary : null,
              ),
            ),
          ),
          if (onTap != null)
            Icon(
              Icons.chevron_right,
              size: 18,
              color: theme.colorScheme.primary,
            ),
        ],
      ),
    );
    if (onTap == null && !copyable) return row;
    final tile = InkWell(
      onTap: onTap,
      onLongPress: copyable || onTap == null
          ? () {
              Clipboard.setData(ClipboardData(text: value));
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    AppLocalizations.of(context).copiedToClipboard(value),
                  ),
                  duration: const Duration(seconds: 1),
                ),
              );
            }
          : null,
      child: row,
    );
    return tooltip == null ? tile : Tooltip(message: tooltip!, child: tile);
  }
}

class _OrderDetailCard extends StatelessWidget {
  const _OrderDetailCard({required this.order, this.baseCurrency});

  final OrderDetail order;
  final String? baseCurrency;

  /// Nachkommastellen einheitlich für die ganze Staffel (2–5).
  int get _digits => order.prices
      .map(
        (p) => p.pricePerUnit
            .toStringAsFixed(5)
            .replaceFirst(RegExp(r'0+$'), '')
            .split('.')
            .last
            .length,
      )
      .fold(2, (a, b) => b > a ? b : a)
      .clamp(2, 5);

  String _price(String locale, double value, String? iso) {
    final digits = _digits;
    final code = iso ?? baseCurrency;
    if (code == null) {
      return NumberFormat.decimalPatternDigits(
        locale: locale,
        decimalDigits: digits,
      ).format(value);
    }
    return NumberFormat.simpleCurrency(
      locale: locale,
      name: code,
      decimalDigits: digits,
    ).format(value);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final qty = NumberFormat.decimalPattern(locale);
    final url = order.url == null ? null : Uri.tryParse(order.url!);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.local_shipping_outlined,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        order.supplier?.name ?? '—',
                        style: theme.textTheme.titleMedium,
                      ),
                      if (order.supplierPartNumber.isNotEmpty)
                        SelectableText(
                          l.orderNumber(order.supplierPartNumber),
                          style: theme.textTheme.bodySmall,
                        ),
                    ],
                  ),
                ),
                if (url != null)
                  IconButton(
                    icon: const Icon(Icons.open_in_new, size: 20),
                    onPressed: () => openExternal(context, url),
                  ),
              ],
            ),
            if (order.obsolete)
              Padding(
                padding: const EdgeInsets.only(left: 36, top: 4),
                child: Text(
                  l.obsolete,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            if (order.prices.isNotEmpty) ...[
              const SizedBox(height: 8),
              Padding(
                padding: const EdgeInsets.only(left: 36, right: 8),
                child: Table(
                  columnWidths: const {
                    0: IntrinsicColumnWidth(),
                    1: FlexColumnWidth(),
                  },
                  children: [
                    for (final p in order.prices)
                      TableRow(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Text(
                              l.priceTier(qty.format(p.minQuantity)),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 2),
                            child: Text(
                              _price(locale, p.pricePerUnit, p.currencyIso),
                              textAlign: TextAlign.end,
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              if (order.pricesIncludeVat != null)
                Padding(
                  padding: const EdgeInsets.only(left: 36, top: 4),
                  child: Text(
                    order.pricesIncludeVat! ? l.pricesInclVat : l.pricesExclVat,
                    style: theme.textTheme.bodySmall,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Eintrag im Menü einer Bestandskarte.
class LotAction {
  const LotAction(this.icon, this.label, this.onTap, {this.enabled = true});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool enabled;
}

class _LotCard extends StatelessWidget {
  const _LotCard({
    required this.part,
    required this.lot,
    required this.highlighted,
    required this.onWithdraw,
    required this.onAdd,
    this.onShowLocation,
    this.extraActions = const [],
  });

  final Part part;
  final PartLot lot;
  final bool highlighted;
  final VoidCallback onWithdraw;
  final VoidCallback onAdd;
  final VoidCallback? onShowLocation;

  /// Weitere Aktionen im Menü (Umlagern, Etikett …).
  final List<LotAction> extraActions;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final location = lot.storageLocation;
    final date = DateFormat.yMd(
      Localizations.localeOf(context).toLanguageTag(),
    );
    final expired = lot.isExpired(DateTime.now());

    final extra = <Widget>[
      if (lot.description.isNotEmpty)
        Text(lot.description, style: theme.textTheme.bodyMedium),
      if (lot.comment.isNotEmpty)
        LinkifiedText(lot.comment, style: theme.textTheme.bodySmall),
      if (lot.expirationDate != null)
        Text(
          expired
              ? l.lotExpired(date.format(lot.expirationDate!.toLocal()))
              : l.lotExpires(date.format(lot.expirationDate!.toLocal())),
          style: theme.textTheme.bodySmall?.copyWith(
            color: expired ? scheme.error : null,
          ),
        ),
      if (lot.userBarcode != null)
        Text(l.lotBarcode(lot.userBarcode!), style: theme.textTheme.bodySmall),
      if (lot.lastStocktakeAt != null)
        Text(
          l.lotStocktake(date.format(lot.lastStocktakeAt!.toLocal())),
          style: theme.textTheme.bodySmall,
        ),
      if (lot.owner != null)
        Text(l.lotOwner(lot.owner!.name), style: theme.textTheme.bodySmall),
    ];

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: highlighted
          ? RoundedRectangleBorder(
              side: BorderSide(color: scheme.primary, width: 2),
              borderRadius: BorderRadius.circular(12),
            )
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
                  child: InkWell(
                    onTap: onShowLocation,
                    child: Semantics(
                      hint: onShowLocation == null
                          ? null
                          : l.showPartsInLocation,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            location?.name ?? l.noStorageLocation,
                            style: theme.textTheme.titleMedium?.copyWith(
                              color: onShowLocation != null
                                  ? scheme.primary
                                  : null,
                            ),
                          ),
                          if (location != null &&
                              location.fullPath != location.name)
                            Text(
                              location.fullPath,
                              style: theme.textTheme.bodySmall,
                            ),
                        ],
                      ),
                    ),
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
            if (extra.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(left: 36, top: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: extra,
                ),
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
                if (extraActions.isNotEmpty) ...[
                  PopupMenuButton<LotAction>(
                    key: Key('lot.${lot.id}.more'),
                    tooltip: l.moreActions,
                    onSelected: (a) => a.onTap(),
                    itemBuilder: (_) => [
                      for (final a in extraActions)
                        PopupMenuItem(
                          value: a,
                          enabled: a.enabled,
                          child: ListTile(
                            leading: Icon(a.icon),
                            title: Text(a.label),
                            contentPadding: EdgeInsets.zero,
                          ),
                        ),
                    ],
                  ),
                  const Spacer(),
                ],
                TextButton.icon(
                  onPressed: lot.instockUnknown || lot.amount <= 0
                      ? null
                      : onWithdraw,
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

/// Anhang in einer Liste: Bilder und PDFs öffnen sich in der App,
/// Webseiten im Browser, andere Dateien lassen sich teilen/speichern. Private Anhänge (nur mit Browser-Sitzung) sind
/// ausgegraut.
class AttachmentTile extends ConsumerWidget {
  const AttachmentTile({super.key, required this.attachment});

  final Attachment attachment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final a = attachment;
    return ListTile(
      leading: Icon(
        a.isPdf
            ? Icons.picture_as_pdf_outlined
            : a.looksLikeImage
            ? Icons.image_outlined
            : Icons.attach_file,
      ),
      title: Text(a.name),
      subtitle: a.mediaUrl == null ? Text(l.privateAttachment) : null,
      enabled: a.mediaUrl != null,
      trailing: a.mediaUrl == null
          ? null
          : const Icon(Icons.chevron_right, size: 18),
      onTap: a.mediaUrl == null
          ? null
          : () {
              final url = ref
                  .read(partDbApiProvider)
                  ?.resolveMediaUrl(a.mediaUrl);
              // Bilder in der Großansicht; alles andere prüft der Viewer am
              // Inhalt (PDF anzeigen, Webseite im Browser, sonst teilen).
              if (url == null) {
                openExternal(context, url);
              } else if (a.looksLikeImage && !a.isPdf) {
                showImageViewer(context, url, title: a.name);
              } else {
                showDocumentViewer(context, url, title: a.name);
              }
            },
    );
  }
}
