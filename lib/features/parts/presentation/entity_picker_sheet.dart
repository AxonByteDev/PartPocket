import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/models/part.dart';
import '../../../core/ui/failure_messages.dart';
import '../../../l10n/app_localizations.dart';

/// Ergebnis der Auswahl: `null` = abgebrochen.
class EntityPick {
  const EntityPick(this.entity);

  /// `null` = Filter entfernen.
  final EntityRef? entity;
}

/// Durchsuchbare Auswahlliste für Kategorie/Lagerort (zeigt den vollen Pfad).
Future<EntityPick?> showEntityPicker(
  BuildContext context, {
  required String title,
  required FutureProvider<List<EntityRef>> provider,
  EntityRef? selected,
}) => showModalBottomSheet<EntityPick>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) =>
      _EntityPicker(title: title, provider: provider, selected: selected),
);

class _EntityPicker extends ConsumerStatefulWidget {
  const _EntityPicker({
    required this.title,
    required this.provider,
    this.selected,
  });

  final String title;
  final FutureProvider<List<EntityRef>> provider;
  final EntityRef? selected;

  @override
  ConsumerState<_EntityPicker> createState() => _EntityPickerState();
}

class _EntityPickerState extends ConsumerState<_EntityPicker> {
  String _filter = '';

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(widget.provider);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, scrollController) => Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.title,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                if (widget.selected != null)
                  TextButton(
                    onPressed: () =>
                        Navigator.pop(context, const EntityPick(null)),
                    child: Text(l.clearFilter),
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              autofocus: false,
              decoration: InputDecoration(
                hintText: l.pickerSearchHint,
                prefixIcon: const Icon(Icons.search),
                isDense: true,
              ),
              onChanged: (v) =>
                  setState(() => _filter = v.trim().toLowerCase()),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: async.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    ErrorBanner(e),
                    TextButton(
                      onPressed: () => ref.invalidate(widget.provider),
                      child: Text(l.retry),
                    ),
                  ],
                ),
              ),
              data: (items) {
                final visible = _filter.isEmpty
                    ? items
                    : items
                          .where(
                            (e) => e.fullPath.toLowerCase().contains(_filter),
                          )
                          .toList();
                if (visible.isEmpty) return Center(child: Text(l.pickerEmpty));
                return ListView.builder(
                  controller: scrollController,
                  itemCount: visible.length,
                  itemBuilder: (context, i) {
                    final e = visible[i];
                    final parent = e.fullPath == e.name
                        ? null
                        : e.fullPath
                              .substring(0, e.fullPath.length - e.name.length)
                              .replaceFirst(RegExp(r'\s*→\s*$'), '');
                    return ListTile(
                      title: Text(e.name),
                      subtitle: parent == null || parent.isEmpty
                          ? null
                          : Text(parent),
                      selected: e == widget.selected,
                      trailing: e == widget.selected
                          ? const Icon(Icons.check)
                          : null,
                      onTap: () => Navigator.pop(context, EntityPick(e)),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
