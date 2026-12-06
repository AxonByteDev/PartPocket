import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/models/part.dart';
import '../../../core/ui/failure_messages.dart';
import '../../../core/ui/image_viewer.dart';
import '../../../core/ui/linkified_text.dart';
import '../../../core/ui/share.dart';
import '../../../l10n/app_localizations.dart';
import '../../parts/application/parts_providers.dart';
import '../../parts/presentation/part_detail_screen.dart';
import '../../parts/presentation/part_widgets.dart';
import '../../parts/presentation/stock_change_sheet.dart';
import '../application/projects_providers.dart';
import '../data/projects_repository.dart';
import 'projects_screen.dart';

/// Projekt ansehen und bauen: Stückliste als Pickliste, nach Lagerort sortiert.
class ProjectBuildScreen extends ConsumerWidget {
  const ProjectBuildScreen({super.key, required this.projectId});

  final int projectId;

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    ProjectBuild build,
    BomLine line,
  ) async {
    final l = AppLocalizations.of(context);
    final part = line.part;
    final ctrl = ref.read(projectBuildProvider(projectId).notifier);
    if (part == null) {
      ctrl.setPicked(line.entry.id, !build.picked.contains(line.entry.id));
      return;
    }
    final lots = line.stockedLots;
    final needed = line.needed(build.buildCount);

    // Mehrere Bestände → erst auswählen; genau einer → direkt entnehmen.
    PartLot? lot = lots.length == 1 ? lots.single : null;
    if (lots.length != 1) {
      final choice = await showModalBottomSheet<_PickChoice>(
        context: context,
        useSafeArea: true,
        showDragHandle: true,
        isScrollControlled: true,
        builder: (_) => _LotChooser(line: line, needed: needed),
      );
      if (choice == null || !context.mounted) return;
      switch (choice) {
        case _MarkOnly():
          ctrl.setPicked(line.entry.id, true);
          return;
        case _OpenPart():
          context.push('/parts/${part.id}');
          return;
        case _UseLot(:final lot0):
          lot = lot0;
      }
    }

    final suggested = needed < lot!.amount ? needed : lot.amount;
    final updated = await showStockChangeSheet(
      context,
      part: part,
      lot: lot,
      mode: StockChangeMode.withdraw,
      initialAmount: part.usesIntegerAmounts
          ? suggested.ceilToDouble().clamp(1, double.infinity)
          : suggested,
      initialComment: l.pickComment(build.project.name, build.buildCount),
    );
    if (updated == null || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          l.stockChanged(formatAmount(context, updated.amount, part.unit)),
        ),
      ),
    );
    ref.invalidate(partDetailProvider(part.id));
    await ctrl.afterWithdraw(line.entry);
    if (!context.mounted) return;
    final fresh = ref
        .read(projectBuildProvider(projectId))
        .value
        ?.lines
        .firstWhere((x) => x.entry.id == line.entry.id)
        .part;
    if (fresh != null) ref.read(partSearchProvider.notifier).updatePart(fresh);
  }

  /// Gepickte Positionen ausbuchen: 1. Übersicht prüfen, 2. ausdrücklich
  /// bestätigen, erst dann wird in Part-DB gebucht.
  Future<void> _bookOut(
    BuildContext context,
    WidgetRef ref,
    ProjectBuild build,
  ) async {
    final l = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final plans = planBookOut(build.pendingBookOut, build.buildCount);
    final possible = plans.where((p) => p.possible).length;

    final reviewed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _BookOutReview(data: build, plans: plans),
    );
    if (reviewed != true || possible == 0 || !context.mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.outbox_outlined),
        title: Text(l.bookOutConfirmTitle),
        content: Text(l.bookOutConfirmBody(possible)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l.cancelButton),
          ),
          FilledButton(
            key: const Key('build.bookOut.confirm'),
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.bookOutConfirmButton),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final progress = ValueNotifier((0, possible));
    final nav = Navigator.of(context, rootNavigator: true);
    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (context) => PopScope(
          canPop: false,
          child: AlertDialog(
            content: ValueListenableBuilder(
              valueListenable: progress,
              builder: (context, v, _) => Row(
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(width: 20),
                  Expanded(child: Text(l.bookOutProgress(v.$1, v.$2))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    final BookOutResult result;
    try {
      result = await ref
          .read(projectBuildProvider(projectId).notifier)
          .bookOut(
            plans,
            comment: l.pickComment(build.project.name, build.buildCount),
            onProgress: (d, t) => progress.value = (d, t),
          );
    } finally {
      nav.pop();
      progress.dispose();
    }
    final failed = result.failed
        .map(
          (f) => f.$1.line.entry.label.isNotEmpty
              ? f.$1.line.entry.label
              : f.$1.line.part!.name,
        )
        .join(', ');
    messenger.showSnackBar(
      SnackBar(
        duration: Duration(seconds: result.failed.isEmpty ? 4 : 10),
        content: Text(
          [
            if (result.doneCount > 0) l.bookOutDone(result.doneCount),
            if (failed.isNotEmpty) l.bookOutFailed(failed),
          ].join('\n'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(projectBuildProvider(projectId));
    final ctrl = ref.read(projectBuildProvider(projectId).notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text(async.value?.project.name ?? l.navProjects),
        actions: [
          if ((async.value?.missingCount ?? 0) > 0)
            Builder(
              builder: (context) => IconButton(
                key: const Key('build.shareMissing'),
                tooltip: l.projectShareMissing,
                icon: const Icon(Icons.ios_share),
                onPressed: () {
                  final b = async.value!;
                  shareText(
                    context,
                    missingPartsText(
                      b,
                      title: l.projectMissingListTitle(
                        b.project.name,
                        b.buildCount,
                      ),
                      amount: (line, v) =>
                          formatAmount(context, v, line.part?.unit),
                    ),
                    subject: l.projectShareMissing,
                  );
                },
              ),
            ),
          if ((async.value?.picked.isNotEmpty ?? false))
            IconButton(
              tooltip: l.projectResetPicked,
              onPressed: ctrl.resetPicked,
              icon: const Icon(Icons.remove_done),
            ),
        ],
      ),
      body: switch (async) {
        AsyncValue(:final value?) => RefreshIndicator(
          onRefresh: ctrl.reload,
          child: _BuildView(
            data: value,
            onPick: (line) => _pick(context, ref, value, line),
            onToggle: (line, v) => ctrl.setPicked(line.entry.id, v),
            onCount: ctrl.setBuildCount,
            onBookOut: () => _bookOut(context, ref, value),
          ),
        ),
        AsyncValue(:final error?) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            ErrorBanner(error),
            TextButton(
              onPressed: () => ref.invalidate(projectBuildProvider(projectId)),
              child: Text(l.retry),
            ),
          ],
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _BuildView extends StatelessWidget {
  const _BuildView({
    required this.data,
    required this.onPick,
    required this.onToggle,
    required this.onCount,
    required this.onBookOut,
  });

  final ProjectBuild data;
  final void Function(BomLine) onPick;
  final void Function(BomLine, bool) onToggle;
  final void Function(int) onCount;
  final VoidCallback onBookOut;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final p = data.project;
    final b = data;
    final lines = b.sortedLines;
    final missing = b.missingCount;

    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AttachmentThumbnail(
                attachment: p.picture,
                size: 96,
                icon: Icons.developer_board,
                useFullImage: true,
                enlargeOnTap: true,
                title: p.name,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p.name, style: theme.textTheme.titleLarge),
                    if (p.status != null) ...[
                      const SizedBox(height: 4),
                      Chip(
                        label: Text(projectStatusLabel(l, p.status!)),
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        if (p.description.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: _ExpandableText(p.description),
          ),
        if (p.comment.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: LinkifiedText(p.comment, style: theme.textTheme.bodySmall),
          ),
        if (p.attachments.isNotEmpty)
          ExpansionTile(
            key: const Key('project.documents'),
            leading: const Icon(Icons.folder_open_outlined),
            title: Text(l.projectDocuments(p.attachments.length)),
            initiallyExpanded: p.attachments.length <= 3,
            shape: const Border(),
            collapsedShape: const Border(),
            children: [
              for (final a in p.attachments) AttachmentTile(attachment: a),
            ],
          ),
        const SizedBox(height: 12),
        Card(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        l.projectBuildCount,
                        style: theme.textTheme.titleMedium,
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: b.buildCount > 1
                          ? () => onCount(b.buildCount - 1)
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    SizedBox(
                      width: 48,
                      child: Text(
                        '${b.buildCount}',
                        key: const Key('build.count'),
                        textAlign: TextAlign.center,
                        style: theme.textTheme.headlineSmall,
                      ),
                    ),
                    IconButton.filledTonal(
                      key: const Key('build.inc'),
                      onPressed: () => onCount(b.buildCount + 1),
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (b.lines.isNotEmpty) ...[
                  LinearProgressIndicator(
                    value: b.picked.length / b.lines.length,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    l.projectPickedProgress(b.picked.length, b.lines.length),
                  ),
                ],
                Text(
                  missing == 0
                      ? l.projectAllAvailable
                      : l.projectMissing(missing),
                  style: TextStyle(
                    color: missing == 0
                        ? theme.colorScheme.primary
                        : theme.colorScheme.error,
                  ),
                ),
                const SizedBox(height: 8),
                Text(l.bookOutHint, style: theme.textTheme.bodySmall),
                if (b.pendingBookOut.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    key: const Key('build.bookOut'),
                    onPressed: onBookOut,
                    icon: const Icon(Icons.outbox_outlined),
                    label: Text(l.bookOutButton(b.pendingBookOut.length)),
                  ),
                ],
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
          child: Text(
            l.projectBomTitle(b.lines.length),
            style: theme.textTheme.titleMedium,
          ),
        ),
        if (lines.isEmpty)
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(l.projectBomEmpty),
          ),
        for (final line in lines)
          _BomTile(
            line: line,
            buildCount: b.buildCount,
            picked: b.picked.contains(line.entry.id),
            withdrawn: b.withdrawn.contains(line.entry.id),
            onTap: () => onPick(line),
            onToggle: (v) => onToggle(line, v),
          ),
        const SizedBox(height: 24),
      ],
    );
  }
}

class _BomTile extends StatelessWidget {
  const _BomTile({
    required this.line,
    required this.buildCount,
    required this.picked,
    required this.onTap,
    required this.onToggle,
    this.withdrawn = false,
  });

  final BomLine line;
  final int buildCount;
  final bool picked;
  final bool withdrawn;
  final VoidCallback onTap;
  final void Function(bool) onToggle;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final part = line.part;
    final e = line.entry;
    final unit = part?.unit;
    final enough = line.enoughFor(buildCount);
    final locations = line.stockedLots
        .map((x) => x.storageLocation?.fullPath ?? l.noStorageLocation)
        .toSet()
        .join(', ');

    final title = [
      if (e.label.isNotEmpty) e.label,
      part?.name ?? e.part?.name ?? (e.label.isEmpty ? '—' : null),
    ].whereType<String>().join(' · ');

    final status = part == null
        ? (e.part == null ? l.bomNoPart : null)
        : '${l.bomNeeded(formatAmount(context, line.needed(buildCount), unit))}'
              ' · ${l.bomAvailable(formatAmount(context, line.available, unit))}';

    final muted = picked ? theme.colorScheme.onSurfaceVariant : null;

    return ListTile(
      onTap: onTap,
      leading: Checkbox(value: picked, onChanged: (v) => onToggle(v ?? false)),
      title: Text(
        title,
        style: TextStyle(
          color: muted,
          decoration: picked ? TextDecoration.lineThrough : null,
        ),
      ),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (withdrawn)
            Row(
              children: [
                Icon(Icons.outbox, size: 14, color: theme.colorScheme.primary),
                const SizedBox(width: 4),
                Text(
                  l.bomWithdrawn,
                  style: TextStyle(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          if (status != null)
            Text(
              status,
              style: TextStyle(
                color: part != null && !enough && !picked
                    ? theme.colorScheme.error
                    : muted,
                fontWeight: part != null && !enough ? FontWeight.w600 : null,
              ),
            ),
          if (part != null)
            Row(
              children: [
                Icon(Icons.place_outlined, size: 14, color: muted),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    locations.isEmpty ? l.bomNoStock : locations,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          if (e.comment.isNotEmpty)
            Text(
              e.comment,
              style: theme.textTheme.bodySmall,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
        ],
      ),
      trailing: part == null
          ? null
          : PartThumbnail(part: part, size: 40, enlargeOnTap: true),
    );
  }
}

sealed class _PickChoice {
  const _PickChoice();
}

class _UseLot extends _PickChoice {
  const _UseLot(this.lot0);
  final PartLot lot0;
}

class _MarkOnly extends _PickChoice {
  const _MarkOnly();
}

class _OpenPart extends _PickChoice {
  const _OpenPart();
}

/// Auswahl des Bestands, aus dem entnommen wird.
class _LotChooser extends StatelessWidget {
  const _LotChooser({required this.line, required this.needed});

  final BomLine line;
  final double needed;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final part = line.part!;
    final lots = line.stockedLots;

    return Padding(
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(part.name, style: theme.textTheme.titleLarge),
                Text(l.bomNeeded(formatAmount(context, needed, part.unit))),
                const SizedBox(height: 8),
                Text(
                  lots.isEmpty ? l.bomNoStock : l.pickChooseLot,
                  style: theme.textTheme.titleSmall,
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final lot in lots)
                  ListTile(
                    leading: const Icon(Icons.inventory_2_outlined),
                    title: Text(
                      lot.storageLocation?.fullPath ?? l.noStorageLocation,
                    ),
                    subtitle: lot.description.isEmpty
                        ? null
                        : Text(lot.description),
                    trailing: Text(
                      formatAmount(context, lot.amount, part.unit),
                      style: theme.textTheme.titleMedium,
                    ),
                    onTap: () => Navigator.pop(context, _UseLot(lot)),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              children: [
                TextButton.icon(
                  onPressed: () => Navigator.pop(context, const _MarkOnly()),
                  icon: const Icon(Icons.check),
                  label: Text(l.pickMarkOnly),
                ),
                TextButton.icon(
                  onPressed: () => Navigator.pop(context, const _OpenPart()),
                  icon: const Icon(Icons.open_in_new),
                  label: Text(l.openPart),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ExpandableText extends StatefulWidget {
  const _ExpandableText(this.text);
  final String text;

  @override
  State<_ExpandableText> createState() => _ExpandableTextState();
}

class _ExpandableTextState extends State<_ExpandableText> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => setState(() => _expanded = !_expanded),
    child: AnimatedSize(
      duration: const Duration(milliseconds: 150),
      alignment: Alignment.topCenter,
      child: _expanded
          ? LinkifiedText(widget.text)
          : Text(widget.text, maxLines: 3, overflow: TextOverflow.ellipsis),
    ),
  );
}

/// Übersicht vor dem Ausbuchen: was wird woraus abgezogen, was übersprungen.
class _BookOutReview extends StatelessWidget {
  const _BookOutReview({required this.data, required this.plans});

  final ProjectBuild data;
  final List<BookOutPlan> plans;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final possible = plans.where((p) => p.possible).length;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.bookOutTitle, style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              Text(l.bookOutIntro(data.project.name, data.buildCount)),
            ],
          ),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            children: [
              for (final p in plans)
                ListTile(
                  leading: Icon(
                    p.possible ? Icons.outbox_outlined : Icons.block,
                    color: p.possible ? null : theme.colorScheme.error,
                  ),
                  title: Text(
                    [
                      if (p.line.entry.label.isNotEmpty) p.line.entry.label,
                      p.line.part!.name,
                    ].join(' · '),
                  ),
                  subtitle: Text(
                    p.possible
                        ? p.allocations
                              .map(
                                (a) => l.bookOutFrom(
                                  formatAmount(
                                    context,
                                    a.amount,
                                    p.line.part!.unit,
                                  ),
                                  a.lot.storageLocation?.fullPath ??
                                      l.noStorageLocation,
                                ),
                              )
                              .join('\n')
                        : l.bookOutSkipped(
                            formatAmount(
                              context,
                              p.allocated,
                              p.line.part!.unit,
                            ),
                            formatAmount(context, p.needed, p.line.part!.unit),
                          ),
                    style: p.possible
                        ? null
                        : TextStyle(color: theme.colorScheme.error),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
          child: possible == 0
              ? Text(
                  l.bookOutNothing,
                  style: TextStyle(color: theme.colorScheme.error),
                )
              : Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text(l.cancelButton),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton(
                        key: const Key('build.bookOut.review'),
                        onPressed: () => Navigator.pop(context, true),
                        child: Text(l.bookOutContinue),
                      ),
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}
