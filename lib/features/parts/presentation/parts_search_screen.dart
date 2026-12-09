import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/models/part.dart';
import '../../../core/ui/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../application/part_creation_providers.dart';
import '../application/parts_providers.dart';
import 'entity_picker_sheet.dart';
import 'part_widgets.dart';

/// Bauteilsuche mit Filter nach Kategorie und Lagerort.
class PartsSearchScreen extends ConsumerStatefulWidget {
  const PartsSearchScreen({super.key});

  static const searchFieldKey = Key('parts.search');

  @override
  ConsumerState<PartsSearchScreen> createState() => _PartsSearchScreenState();
}

class _PartsSearchScreenState extends ConsumerState<PartsSearchScreen> {
  late final TextEditingController _text;
  final _scroll = ScrollController();
  Timer? _debounce;

  @override
  void initState() {
    super.initState();
    _text = TextEditingController(
      text: ref.read(partSearchProvider).filter.text,
    );
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 400) {
        ref.read(partSearchProvider.notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _onTextChanged(String value) {
    setState(() {}); // Löschen-Button ein-/ausblenden
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 350),
      () => ref.read(partSearchProvider.notifier).setText(value),
    );
  }

  Future<void> _pickCategory(EntityRef? current) async {
    final l = AppLocalizations.of(context);
    final pick = await showEntityPicker(
      context,
      title: l.filterCategory,
      provider: categoriesProvider,
      selected: current,
    );
    if (pick != null) {
      ref.read(partSearchProvider.notifier).setCategory(pick.entity);
    }
  }

  Future<void> _pickLocation(EntityRef? current) async {
    final l = AppLocalizations.of(context);
    final pick = await showEntityPicker(
      context,
      title: l.filterLocation,
      provider: storageLocationsProvider,
      selected: current,
    );
    if (pick != null) {
      ref.read(partSearchProvider.notifier).setStorageLocation(pick.entity);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final state = ref.watch(partSearchProvider);
    final filter = state.filter;

    return Scaffold(
      appBar: AppBar(
        title: Text(l.navParts),
        actions: [
          if (ref.watch(canCreateFromProviderProvider))
            IconButton(
              key: const Key('parts.newFromProvider'),
              tooltip: l.providerImportTitle,
              icon: const Icon(Icons.add_circle_outline),
              onPressed: () => context.push('/parts/new'),
            ),
          IconButton(
            key: const Key('parts.shopping'),
            tooltip: l.shoppingTitle,
            icon: const Icon(Icons.shopping_cart_outlined),
            onPressed: () => context.push('/parts/shopping'),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(112),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Column(
              children: [
                TextField(
                  key: PartsSearchScreen.searchFieldKey,
                  controller: _text,
                  textInputAction: TextInputAction.search,
                  autocorrect: false,
                  onChanged: _onTextChanged,
                  onSubmitted: (v) {
                    _debounce?.cancel();
                    ref.read(partSearchProvider.notifier).setText(v);
                  },
                  decoration: InputDecoration(
                    hintText: l.searchHint,
                    prefixIcon: const Icon(Icons.search),
                    isDense: true,
                    suffixIcon: _text.text.isEmpty
                        ? null
                        : IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _text.clear();
                              ref.read(partSearchProvider.notifier).setText('');
                              setState(() {});
                            },
                          ),
                  ),
                ),
                const SizedBox(height: 8),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _FilterChip(
                        icon: Icons.category_outlined,
                        label: l.filterCategory,
                        value: filter.category,
                        onTap: () => _pickCategory(filter.category),
                        onClear: () => ref
                            .read(partSearchProvider.notifier)
                            .setCategory(null),
                      ),
                      const SizedBox(width: 8),
                      _FilterChip(
                        icon: Icons.inventory_2_outlined,
                        label: l.filterLocation,
                        value: filter.storageLocation,
                        onTap: () => _pickLocation(filter.storageLocation),
                        onClear: () => ref
                            .read(partSearchProvider.notifier)
                            .setStorageLocation(null),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.read(partSearchProvider.notifier).refresh(),
        child: _buildBody(context, state),
      ),
    );
  }

  Widget _buildBody(BuildContext context, PartSearchState state) {
    final l = AppLocalizations.of(context);
    if (state.loading && state.items.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state.error != null && state.items.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          ErrorBanner(state.error!),
          TextButton(
            onPressed: () => ref.read(partSearchProvider.notifier).refresh(),
            child: Text(l.retry),
          ),
        ],
      );
    }
    if (state.items.isEmpty) {
      return ListView(
        children: [
          Padding(
            padding: const EdgeInsets.all(32),
            child: Center(child: Text(l.noPartsFound)),
          ),
        ],
      );
    }
    return ListView.separated(
      controller: _scroll,
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount:
          state.items.length + (state.hasMore || state.error != null ? 1 : 0),
      separatorBuilder: (_, _) => const Divider(height: 1, indent: 76),
      itemBuilder: (context, i) {
        if (i >= state.items.length) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: state.error != null
                ? TextButton(
                    onPressed: () =>
                        ref.read(partSearchProvider.notifier).loadMore(),
                    child: Text(l.retry),
                  )
                : const Center(child: CircularProgressIndicator()),
          );
        }
        return PartListTile(part: state.items[i]);
      },
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    required this.onClear,
  });

  final IconData icon;
  final String label;
  final EntityRef? value;
  final VoidCallback onTap;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final v = value;
    if (v == null) {
      return ActionChip(
        avatar: Icon(icon, size: 18),
        label: Text(label),
        onPressed: onTap,
      );
    }
    return InputChip(
      avatar: Icon(icon, size: 18),
      label: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 200),
        child: Text(v.name, overflow: TextOverflow.ellipsis),
      ),
      selected: true,
      showCheckmark: false,
      onPressed: onTap,
      onDeleted: onClear,
    );
  }
}

class PartListTile extends StatelessWidget {
  const PartListTile({super.key, required this.part});

  final Part part;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final locations = part.lots
        .map((lot) => lot.storageLocation?.name)
        .whereType<String>()
        .toSet()
        .join(', ');
    final unknown =
        part.lots.isNotEmpty && part.lots.every((lot) => lot.instockUnknown);

    return ListTile(
      leading: PartThumbnail(part: part, enlargeOnTap: true),
      title: Text(part.name, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (part.description.isNotEmpty)
            Text(
              part.description,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          if (locations.isNotEmpty)
            Row(
              children: [
                Icon(
                  Icons.inventory_2_outlined,
                  size: 14,
                  color: scheme.onSurfaceVariant,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    locations,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
              ],
            ),
        ],
      ),
      trailing: Text(
        unknown ? '?' : formatAmount(context, part.totalInstock, part.unit),
        semanticsLabel: unknown
            ? l.amountUnknown
            : l.inStock(formatAmount(context, part.totalInstock, part.unit)),
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: part.isBelowMinimum ? scheme.error : null,
        ),
      ),
      onTap: () => context.push('/parts/${part.id}'),
    );
  }
}
