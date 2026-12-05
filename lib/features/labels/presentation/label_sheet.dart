import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/api/models/label.dart';
import '../../../core/ui/failure_messages.dart';
import '../../../core/ui/share.dart';
import '../../../l10n/app_localizations.dart';

/// Profile für [type]: passende zuerst, danach alle übrigen.
final labelProfilesProvider = FutureProvider.autoDispose
    .family<(List<LabelProfileRef>, List<LabelProfileRef>), LabelElementType>((
      ref,
      type,
    ) async {
      final api = ref.watch(partDbApiProvider);
      if (api == null) throw StateError('not logged in');
      final (matching, all) = await (
        api.getLabelProfiles(supporting: type),
        api.getLabelProfiles(),
      ).wait;
      final ids = {for (final p in matching) p.id};
      return (matching, all.where((p) => !ids.contains(p.id)).toList());
    });

/// Etikett über ein Part-DB-Profil als PDF erzeugen und teilen/drucken.
Future<void> showLabelSheet(
  BuildContext context, {
  required LabelElementType type,
  required int id,
  required String name,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _LabelSheet(type: type, id: id, name: name),
);

class _LabelSheet extends ConsumerStatefulWidget {
  const _LabelSheet({required this.type, required this.id, required this.name});
  final LabelElementType type;
  final int id;
  final String name;

  @override
  ConsumerState<_LabelSheet> createState() => _LabelSheetState();
}

class _LabelSheetState extends ConsumerState<_LabelSheet> {
  int? _busyProfile;
  Object? _error;

  Future<void> _generate(LabelProfileRef profile) async {
    setState(() {
      _busyProfile = profile.id;
      _error = null;
    });
    try {
      final pdf = await ref
          .read(partDbApiProvider)!
          .generateLabelPdf(
            profileId: profile.id,
            type: widget.type,
            ids: [widget.id],
          );
      if (!mounted) return;
      final safe = widget.name.replaceAll(RegExp(r'[^\w\-]+'), '_');
      final fileName = 'Etikett_${safe.isEmpty ? widget.id : safe}.pdf';
      await shareFile(
        context,
        XFile.fromData(pdf, mimeType: 'application/pdf', name: fileName),
        fileName: fileName,
        subject: widget.name,
      );
      if (mounted) Navigator.pop(context);
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _busyProfile = null;
          _error = e;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final async = ref.watch(labelProfilesProvider(widget.type));
    final title = switch (widget.type) {
      LabelElementType.part => l.labelPart,
      LabelElementType.partLot => l.labelLot,
      LabelElementType.storageLocation => l.labelLocation,
    };

    Widget tile(LabelProfileRef p) => ListTile(
      key: Key('label.profile.${p.id}'),
      leading: const Icon(Icons.label_outline),
      title: Text(p.name),
      trailing: _busyProfile == p.id
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : const Icon(Icons.print_outlined),
      enabled: _busyProfile == null,
      onTap: () => _generate(p),
    );

    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleLarge),
                Text(widget.name, style: theme.textTheme.bodyMedium),
                const SizedBox(height: 4),
                Text(l.labelHint, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: ErrorBanner(_error!),
            ),
          Flexible(
            child: switch (async) {
              AsyncValue(:final value?) =>
                value.$1.isEmpty && value.$2.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(l.labelNoProfiles),
                      )
                    : ListView(
                        shrinkWrap: true,
                        children: [
                          for (final p in value.$1) tile(p),
                          if (value.$2.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.fromLTRB(24, 12, 24, 4),
                              child: Text(
                                l.labelOtherProfiles,
                                style: theme.textTheme.labelLarge,
                              ),
                            ),
                            for (final p in value.$2) tile(p),
                          ],
                        ],
                      ),
              AsyncValue(:final error?) => Padding(
                padding: const EdgeInsets.all(16),
                child: ErrorBanner(error),
              ),
              _ => const Padding(
                padding: EdgeInsets.all(24),
                child: Center(child: CircularProgressIndicator()),
              ),
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }
}
