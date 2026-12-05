import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/api/models/part.dart';
import '../../../core/ui/failure_messages.dart';
import '../../../core/ui/image_viewer.dart';
import '../../../l10n/app_localizations.dart';
import '../../parts/application/parts_providers.dart';
import '../../parts/presentation/entity_picker_sheet.dart';
import '../../scanner/data/barcode_resolver.dart';
import '../../scanner/presentation/scan_screen.dart';
import '../application/inventory_controller.dart';
import '../data/inventory_repository.dart';
import 'count_sheet.dart';

class InventoryScreen extends ConsumerWidget {
  const InventoryScreen({super.key});

  Future<void> _count(BuildContext context, PartLot lot) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final updated = await showCountSheet(context, lot);
    if (updated != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l.countSaved)));
    }
  }

  /// Lagerort-Etikett → Liste auf diesen Lagerort einschränken;
  /// Bauteil-/Bestands-Etikett → direkt zählen.
  Future<void> _scan(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final dest = await scanForDestination(context, title: l.inventoryScan);
    if (dest == null || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    switch (dest) {
      case OpenStorageLocation(:final location):
        ref.read(inventoryProvider.notifier).setLocation(location);
        messenger.showSnackBar(
          SnackBar(content: Text(l.inventoryScanLocation(location.fullPath))),
        );
      case OpenPart(:final partId, :final highlightLotId):
        final lots = ref
            .read(inventoryProvider)
            .lots
            .where(
              (x) => highlightLotId != null
                  ? x.id == highlightLotId
                  : x.part?.id == partId,
            )
            .toList();
        if (lots.isEmpty) {
          messenger.showSnackBar(
            SnackBar(content: Text(l.inventoryScanNoLots)),
          );
          return;
        }
        final lot = lots.length == 1
            ? lots.single
            : await showModalBottomSheet<PartLot>(
                context: context,
                showDragHandle: true,
                builder: (context) => SafeArea(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                        child: Text(
                          l.inventoryChooseLot,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      for (final x in sortForFullInventory(lots))
                        ListTile(
                          title: Text(
                            x.storageLocation?.fullPath ?? l.noStorageLocation,
                          ),
                          subtitle: x.description.isEmpty
                              ? null
                              : Text(x.description),
                          trailing: Text(formatLotAmount(context, x.amount)),
                          onTap: () => Navigator.pop(context, x),
                        ),
                    ],
                  ),
                ),
              );
        if (lot != null && context.mounted) await _count(context, lot);
    }
  }

  Future<void> _finish(
    BuildContext context,
    WidgetRef ref,
    InventoryState s,
  ) async {
    final l = AppLocalizations.of(context);
    final open = s.totalInScope - s.countedInScope;
    final ok =
        open == 0 ||
        await showDialog<bool>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(l.inventoryFinishTitle),
                content: Text(l.inventoryFinishMessage(open)),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context, false),
                    child: Text(l.cancelButton),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(context, true),
                    child: Text(l.inventoryFullFinish),
                  ),
                ],
              ),
            ) ==
            true;
    if (ok) await ref.read(inventoryProvider.notifier).finishFullInventory();
  }

  Future<void> _pickLocation(
    BuildContext context,
    WidgetRef ref,
    InventoryState s,
  ) async {
    final l = AppLocalizations.of(context);
    final pick = await showEntityPicker(
      context,
      title: l.filterLocation,
      provider: storageLocationsProvider,
      selected: s.location,
    );
    if (pick != null) {
      ref.read(inventoryProvider.notifier).setLocation(pick.entity);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final s = ref.watch(inventoryProvider);
    final ctrl = ref.read(inventoryProvider.notifier);
    final visible = s.visible;

    return Scaffold(
      appBar: AppBar(
        title: Text(s.fullMode ? l.inventoryFullTitle : l.navInventory),
        actions: [
          IconButton(
            key: const Key('inventory.scan'),
            tooltip: l.inventoryScan,
            icon: const Icon(Icons.qr_code_scanner),
            onPressed: s.lots.isEmpty ? null : () => _scan(context, ref),
          ),
          if (s.fullMode)
            TextButton(
              key: const Key('inventory.finish'),
              onPressed: () => _finish(context, ref, s),
              child: Text(l.inventoryFullFinish),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: ctrl.reload,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: _Header(
                state: s,
                onPickLocation: () => _pickLocation(context, ref, s),
              ),
            ),
            if (s.error != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    children: [
                      ErrorBanner(s.error!),
                      TextButton(onPressed: ctrl.reload, child: Text(l.retry)),
                    ],
                  ),
                ),
              )
            else if (s.loading && s.lots.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: CircularProgressIndicator()),
              )
            else if (visible.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      s.fullMode && s.totalInScope > 0
                          ? l.inventoryFullDone
                          : l.inventoryEmpty,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ),
              )
            else
              SliverList.builder(
                itemCount: visible.length,
                itemBuilder: (context, i) => _LotTile(
                  lot: visible[i],
                  counted:
                      s.fullMode &&
                      s.fullStart != null &&
                      visible[i].lastStocktakeAt != null &&
                      !visible[i].lastStocktakeAt!.isBefore(s.fullStart!),
                  picture: s.pictureOf(visible[i]),
                  onTap: () => _count(context, visible[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Header extends ConsumerWidget {
  const _Header({required this.state, required this.onPickLocation});
  final InventoryState state;
  final VoidCallback onPickLocation;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final ctrl = ref.read(inventoryProvider.notifier);
    final s = state;
    final locale = Localizations.localeOf(context).toLanguageTag();

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (s.fullMode) ...[
            Text(
              l.inventoryFullSince(
                DateFormat.yMd(locale).add_Hm().format(s.fullStart!.toLocal()),
              ),
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: s.totalInScope == 0
                  ? 0
                  : s.countedInScope / s.totalInScope,
            ),
            const SizedBox(height: 4),
            Text(
              l.inventoryFullProgress(s.countedInScope, s.totalInScope),
              key: const Key('inventory.progress'),
              style: theme.textTheme.titleSmall,
            ),
          ] else ...[
            Text(l.inventorySpotHint, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: OutlinedButton.icon(
                key: const Key('inventory.start'),
                onPressed: s.loading ? null : ctrl.startFullInventory,
                icon: const Icon(Icons.playlist_add_check),
                label: Text(l.inventoryFullStart),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              InputChip(
                avatar: const Icon(Icons.place_outlined, size: 18),
                label: Text(s.location?.fullPath ?? l.inventoryAllLocations),
                selected: s.location != null,
                showCheckmark: false,
                onPressed: onPickLocation,
                onDeleted: s.location == null
                    ? null
                    : () => ctrl.setLocation(null),
              ),
              if (s.fullMode)
                FilterChip(
                  label: Text(l.inventoryShowCounted),
                  selected: s.showCounted,
                  onSelected: ctrl.setShowCounted,
                ),
            ],
          ),
          if (s.loading && s.lots.isNotEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: LinearProgressIndicator(minHeight: 2),
            ),
        ],
      ),
    );
  }
}

class _LotTile extends StatelessWidget {
  const _LotTile({
    required this.lot,
    required this.counted,
    required this.onTap,
    this.picture,
  });
  final PartLot lot;
  final bool counted;
  final VoidCallback onTap;
  final Attachment? picture;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final last = lot.lastStocktakeAt;
    final when = last == null
        ? l.inventoryNeverCounted
        : l.inventoryCountedOn(DateFormat.yMd(locale).format(last.toLocal()));
    final location = lot.storageLocation?.fullPath ?? l.noStorageLocation;

    return ListTile(
      onTap: onTap,
      leading: AttachmentThumbnail(
        attachment: picture,
        size: 52,
        icon: Icons.memory,
        enlargeOnTap: true,
        title: lot.part?.name,
      ),
      title: Text(
        lot.part?.name ?? '#${lot.id}',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      subtitle: Text(
        [
          location,
          if (lot.description.isNotEmpty) lot.description,
          when,
        ].join('\n'),
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
      ),
      isThreeLine: true,
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            lot.instockUnknown ? '?' : formatLotAmount(context, lot.amount),
            style: theme.textTheme.titleMedium,
          ),
          Icon(
            counted
                ? Icons.check_circle
                : (last == null ? Icons.help_outline : Icons.history),
            size: 18,
            color: counted
                ? theme.colorScheme.primary
                : theme.colorScheme.onSurfaceVariant,
          ),
        ],
      ),
    );
  }
}
