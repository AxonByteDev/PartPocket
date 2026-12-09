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

  /// Aufgeklappte Einträge. Beim Öffnen ist alles zugeklappt (nur der Weg
  /// zur aktuellen Auswahl ist offen).
  final Set<int> _expanded = {};
  EntityTree? _tree;
  List<EntityRef>? _treeSource;
  bool _initialized = false;

  void _pick(EntityRef e) => Navigator.pop(context, EntityPick(e));

  /// Treffer der Textsuche: flach, mit übergeordnetem Pfad.
  Widget _flatTile(EntityRef e) {
    final parent = EntityTree.parentPath(e);
    final selected = e == widget.selected;
    return ListTile(
      title: Text(e.name),
      subtitle: parent == null ? null : Text(parent),
      selected: selected,
      trailing: selected ? const Icon(Icons.check) : null,
      onTap: () => _pick(e),
    );
  }

  /// Zeile im Baum: Tippen auf einen Eintrag mit Unterebenen klappt ihn
  /// auf/zu, ausgewählt wird er über den Knopf rechts. Einträge ohne
  /// Unterebenen werden direkt per Tippen gewählt.
  Widget _treeTile(AppLocalizations l, EntityTreeRow row) {
    final node = row.node;
    final e = node.entity;
    final selected = e == widget.selected;
    final hasChildren = node.children.isNotEmpty;
    final open = _expanded.contains(e.id);
    void toggle() =>
        setState(() => open ? _expanded.remove(e.id) : _expanded.add(e.id));

    return ListTile(
      key: Key('picker.${e.id}'),
      contentPadding: EdgeInsetsDirectional.only(
        start: 4 + row.depth * 20.0,
        end: 8,
      ),
      leading: hasChildren
          ? IconButton(
              key: Key('picker.${e.id}.toggle'),
              tooltip: open ? l.pickerCollapse : l.pickerExpand,
              icon: Icon(open ? Icons.expand_more : Icons.chevron_right),
              onPressed: toggle,
            )
          : const SizedBox(width: 48),
      title: Text(e.name),
      subtitle: hasChildren
          ? Text(l.pickerChildCount(node.children.length))
          : null,
      selected: selected,
      trailing: hasChildren
          ? IconButton(
              key: Key('picker.${e.id}.select'),
              tooltip: l.pickerSelect,
              icon: Icon(
                selected ? Icons.check_circle : Icons.radio_button_unchecked,
              ),
              onPressed: () => _pick(e),
            )
          : (selected ? const Icon(Icons.check) : null),
      onTap: hasChildren ? toggle : () => _pick(e),
    );
  }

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
                if (_filter.isNotEmpty) {
                  final visible = items
                      .where((e) => e.fullPath.toLowerCase().contains(_filter))
                      .toList();
                  if (visible.isEmpty) {
                    return Center(child: Text(l.pickerEmpty));
                  }
                  return ListView.builder(
                    controller: scrollController,
                    itemCount: visible.length,
                    itemBuilder: (context, i) => _flatTile(visible[i]),
                  );
                }
                if (items.isEmpty) return Center(child: Text(l.pickerEmpty));
                if (!identical(_treeSource, items)) {
                  _treeSource = items;
                  _tree = EntityTree(items);
                }
                final tree = _tree!;
                if (!_initialized) {
                  _initialized = true;
                  // Weg zur aktuellen Auswahl aufklappen, alles andere zu.
                  _expanded.addAll(tree.ancestorIds(widget.selected));
                }
                final rows = tree.visibleRows(_expanded);
                return ListView.builder(
                  controller: scrollController,
                  itemCount: rows.length,
                  itemBuilder: (context, i) => _treeTile(l, rows[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

/// Baum aus der flachen Liste von Kategorien bzw. Lagerorten.
///
/// Die Hierarchie kommt aus `parent` (Verweis auf das übergeordnete
/// Element), sonst aus `full_path` (Part-DB trennt die Ebenen mit „→“).
class EntityTree {
  EntityTree(List<EntityRef> items) {
    final nodes = [for (final e in items) EntityTreeNode(e)];
    final byPath = <String, EntityTreeNode>{};
    for (final n in nodes) {
      byPath.putIfAbsent(n.entity.fullPath, () => n);
    }
    final byId = {for (final n in nodes) n.entity.id: n};
    for (final n in nodes) {
      // Bevorzugt über `parent`, sonst über den Pfad (`full_path`).
      final parentPath = EntityTree.parentPath(n.entity);
      final parent = n.entity.parentId != null
          ? byId[n.entity.parentId]
          : (parentPath == null ? null : byPath[parentPath]);
      if (parent == null || identical(parent, n)) {
        roots.add(n);
      } else {
        parent.children.add(n);
        _parent[n.entity.id] = parent.entity.id;
      }
    }
  }

  final List<EntityTreeNode> roots = [];
  final Map<int, int> _parent = {};

  /// Pfad der übergeordneten Ebene, `null` auf oberster Ebene.
  static String? parentPath(EntityRef e) {
    if (e.fullPath == e.name || !e.fullPath.endsWith(e.name)) return null;
    final p = e.fullPath
        .substring(0, e.fullPath.length - e.name.length)
        .replaceFirst(RegExp(r'\s*→\s*$'), '');
    return p.isEmpty ? null : p;
  }

  /// IDs aller übergeordneten Einträge von [e] (zum Aufklappen).
  Set<int> ancestorIds(EntityRef? e) {
    final result = <int>{};
    var id = e == null ? null : _parent[e.id];
    while (id != null && result.add(id)) {
      id = _parent[id];
    }
    return result;
  }

  /// Sichtbare Zeilen: Kinder nur unter aufgeklappten Einträgen.
  List<EntityTreeRow> visibleRows(Set<int> expanded) {
    final rows = <EntityTreeRow>[];
    void walk(List<EntityTreeNode> nodes, int depth) {
      for (final n in nodes) {
        rows.add(EntityTreeRow(n, depth));
        if (expanded.contains(n.entity.id)) walk(n.children, depth + 1);
      }
    }

    walk(roots, 0);
    return rows;
  }
}

class EntityTreeNode {
  EntityTreeNode(this.entity);
  final EntityRef entity;
  final List<EntityTreeNode> children = [];
}

class EntityTreeRow {
  const EntityTreeRow(this.node, this.depth);
  final EntityTreeNode node;
  final int depth;
}
