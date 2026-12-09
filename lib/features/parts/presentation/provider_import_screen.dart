import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/api/models/info_provider.dart';
import '../../../core/api/models/part.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/ui/code_scanner.dart';
import '../../../core/ui/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../application/part_creation_providers.dart';
import '../application/parts_providers.dart';
import '../data/provider_import_repository.dart';
import 'entity_picker_sheet.dart';

/// Aktive Anbieter auf dem Server (für den Hinweis „keiner eingerichtet“).
final _providersProvider = FutureProvider.autoDispose<List<InfoProvider>>(
  (ref) => ref.watch(providerImportRepositoryProvider).providers(),
);

/// Bauteil über Hersteller-/Händlerdaten anlegen (Part-DB ≥ 2.21.0):
/// Herstellernummer eingeben oder Tüten-Barcode scannen, Treffer wählen,
/// Kategorie (und optional Lagerort + Menge) angeben.
class ProviderImportScreen extends ConsumerStatefulWidget {
  const ProviderImportScreen({super.key, this.initialKeyword});

  /// Sucht beim Öffnen direkt hiernach (`/parts/new?q=…`).
  final String? initialKeyword;

  static const searchFieldKey = Key('providerImport.search');

  @override
  ConsumerState<ProviderImportScreen> createState() =>
      _ProviderImportScreenState();
}

class _ProviderImportScreenState extends ConsumerState<ProviderImportScreen> {
  final _text = TextEditingController();
  bool _loading = false;
  Object? _error;

  /// Vom Nutzer abgewählte Anbieter (Schlüssel), je Server gemerkt.
  /// Standard: alle aktiven.
  Set<String> get _deselected =>
      ref
          .read(sessionControllerProvider)
          .value
          ?.session
          ?.profile
          .deselectedProviders ??
      const {};

  Future<void> _toggleProvider(String key, bool on) => ref
      .read(sessionControllerProvider.notifier)
      .setDeselectedProviders(
        on ? (_deselected.toSet()..remove(key)) : {..._deselected, key},
      );
  List<ProviderSearchResult>? _results;

  /// Namen der Anbieter, die bei der letzten Suche einen Fehler hatten.
  List<String> _skipped = const [];

  @override
  void initState() {
    super.initState();
    final k = widget.initialKeyword?.trim();
    if (k != null && k.isNotEmpty) {
      _text.text = k;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _search(k);
      });
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _search([String? keyword]) async {
    final k = (keyword ?? _text.text).trim();
    if (k.isEmpty) return;
    FocusScope.of(context).unfocus();
    final l = AppLocalizations.of(context);
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      // Aktive Anbieter immer mitgeben (siehe ProviderImportRepository).
      List<InfoProvider>? active;
      try {
        active = await ref.read(_providersProvider.future);
      } on Object {
        active = null; // z. B. fehlende Berechtigung: Server entscheidet
      }
      final keys = active
          ?.map((p) => p.key)
          .where((k) => !_deselected.contains(k))
          .toList();
      if (keys != null && keys.isEmpty) {
        setState(
          () => _error = active!.isEmpty
              ? l.providerNoneConfigured
              : l.providerSelectAtLeastOne,
        );
        return;
      }
      final r = await ref
          .read(providerImportRepositoryProvider)
          .search(k, providers: keys);
      final names = {for (final p in active ?? <InfoProvider>[]) p.key: p.name};
      if (mounted) {
        setState(() {
          _results = r.results;
          _skipped = [for (final key in r.failures.keys) names[key] ?? key];
        });
      }
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _scan() async {
    final l = AppLocalizations.of(context);
    final code = await Navigator.of(context, rootNavigator: true).push<String>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => _RawScanPage(title: l.providerScanTitle),
      ),
    );
    if (code == null || !mounted) return;
    final keyword = keywordFromVendorBarcode(code);
    _text.text = keyword;
    await _search(keyword);
  }

  Future<void> _open(ProviderSearchResult result) async {
    final l = AppLocalizations.of(context);
    final created = await showModalBottomSheet<_Created>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _CreateSheet(result: result),
    );
    if (created == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          created.lotError == null
              ? l.providerCreated
              : l.providerCreatedLotFailed(
                  failureMessage(l, created.lotError!),
                ),
        ),
      ),
    );
    // Neues Bauteil öffnen; die Suche bleibt dahinter im Verlauf.
    context.pushReplacement('/parts/${created.partId}');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.providerImportTitle),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(64),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              key: ProviderImportScreen.searchFieldKey,
              controller: _text,
              autofocus: true,
              autocorrect: false,
              enabled: !_loading,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                hintText: l.providerSearchHint,
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                suffixIcon: IconButton(
                  key: const Key('providerImport.scan'),
                  tooltip: l.providerScanTitle,
                  icon: const Icon(Icons.qr_code_scanner),
                  onPressed: _loading ? null : _scan,
                ),
              ),
            ),
          ),
        ),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _providerChips(l),
          Expanded(child: _body(l)),
        ],
      ),
    );
  }

  /// Aktive Anbieter zum An-/Abwählen.
  Widget _providerChips(AppLocalizations l) {
    final providers = ref.watch(_providersProvider).value;
    if (providers == null || providers.isEmpty) return const SizedBox.shrink();
    final deselected = ref.watch(
      sessionControllerProvider.select(
        (s) => s.value?.session?.profile.deselectedProviders ?? const {},
      ),
    );
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Row(
        children: [
          for (final p in providers) ...[
            FilterChip(
              key: Key('providerImport.provider.${p.key}'),
              label: Text(p.name),
              selected: !deselected.contains(p.key),
              onSelected: _loading ? null : (on) => _toggleProvider(p.key, on),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }

  Widget _body(AppLocalizations l) {
    if (_loading) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 12),
            Text(l.providerSearching),
          ],
        ),
      );
    }
    final error = _error;
    if (error != null) {
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (error is String)
            Text(
              error,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            )
          else if (error is ForbiddenFailure)
            Text(
              l.errorProviderForbidden,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            )
          else
            ErrorBanner(error),
          TextButton(onPressed: _search, child: Text(l.retry)),
        ],
      );
    }
    final results = _results;
    if (results == null) {
      final providers = ref.watch(_providersProvider).value;
      return ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(l.providerIntro, style: Theme.of(context).textTheme.bodyMedium),
          if (ref.watch(isDemoProvider)) ...[
            const SizedBox(height: 16),
            Text(
              l.providerDemoHint,
              key: const Key('providerImport.demoHint'),
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
          ],
          if (providers != null && providers.isEmpty) ...[
            const SizedBox(height: 16),
            Text(
              l.providerNoneConfigured,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      );
    }
    final skipped = _skipped.isEmpty
        ? null
        : Padding(
            key: const Key('providerImport.skipped'),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(
              l.providerSkipped(_skipped.join(', ')),
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
          );
    if (results.isEmpty) {
      return ListView(
        children: [
          ?skipped,
          Padding(
            padding: const EdgeInsets.all(32),
            child: Text(l.providerNoResults, textAlign: TextAlign.center),
          ),
        ],
      );
    }
    final list = ListView.separated(
      itemCount: results.length,
      separatorBuilder: (_, _) => const Divider(height: 1),
      itemBuilder: (context, i) {
        final r = results[i];
        final line = [
          ?r.manufacturer,
          if (r.mpn != null && r.mpn != r.name) r.mpn!,
        ].join(' · ');
        return ListTile(
          key: Key('providerImport.result.$i'),
          title: Text(r.name),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (line.isNotEmpty) Text(line),
              if (r.description.isNotEmpty)
                Text(
                  r.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
            ],
          ),
          trailing: Text(
            r.providerKey,
            style: Theme.of(context).textTheme.labelSmall,
          ),
          onTap: () => _open(r),
        );
      },
    );
    if (skipped == null) return list;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        skipped,
        Expanded(child: list),
      ],
    );
  }
}

class _Created {
  const _Created(this.partId, [this.lotError]);
  final int partId;
  final Object? lotError;
}

/// Kategorie, Lagerort und Menge wählen, dann anlegen.
class _CreateSheet extends ConsumerStatefulWidget {
  const _CreateSheet({required this.result});
  final ProviderSearchResult result;

  @override
  ConsumerState<_CreateSheet> createState() => _CreateSheetState();
}

class _CreateSheetState extends ConsumerState<_CreateSheet> {
  final _amount = TextEditingController();
  late final Future<List<Part>> _existing;
  EntityRef? _category;
  bool _categoryTouched = false;
  EntityRef? _location;
  bool _busy = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    _existing = ref
        .read(providerImportRepositoryProvider)
        .existingParts(widget.result)
        .catchError((Object _) => <Part>[]);
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  Future<void> _createCategory(CategoryPlan plan) async {
    final created = await showDialog<EntityRef>(
      context: context,
      builder: (_) => _NewCategoryDialog(plan: plan),
    );
    if (created == null || !mounted) return;
    ref.invalidate(categoriesProvider);
    setState(() {
      _categoryTouched = true;
      _category = created;
      if (_error is String) _error = null;
    });
  }

  Future<void> _create() async {
    final l = AppLocalizations.of(context);
    final category = _category;
    if (category == null) {
      setState(() => _error = l.providerCategoryRequired);
      return;
    }
    final amount =
        double.tryParse(_amount.text.trim().replaceAll(',', '.')) ?? 0;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final id = await ref
          .read(providerImportRepositoryProvider)
          .create(
            widget.result,
            category: category,
            location: _location,
            amount: amount,
          );
      if (mounted) Navigator.pop(context, _Created(id));
    } on LotAfterCreateFailure catch (e) {
      if (mounted) Navigator.pop(context, _Created(e.partId, e.cause));
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final r = widget.result;

    // Kategorie vorschlagen, solange der Nutzer keine gewählt hat.
    final allCategories = ref.watch(categoriesProvider).value;
    if (!_categoryTouched && _category == null && allCategories != null) {
      _category = suggestCategory(r.category, allCategories);
    }
    // Anbieter-Kategorie fehlt bei dir: Anlegen anbieten.
    final plan = _categoryTouched || allCategories == null
        ? null
        : planCategory(r.category, allCategories);

    final error = _error;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(r.name, style: theme.textTheme.titleLarge),
          if (r.manufacturer != null || r.mpn != null)
            Text(
              [?r.manufacturer, ?r.mpn].join(' · '),
              style: theme.textTheme.bodyMedium,
            ),
          if (r.description.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(r.description, style: theme.textTheme.bodySmall),
          ],
          const SizedBox(height: 4),
          Text(
            l.providerSource(r.providerKey, r.providerId),
            style: theme.textTheme.labelSmall,
          ),
          FutureBuilder<List<Part>>(
            future: _existing,
            builder: (context, snap) {
              final parts = snap.data ?? const [];
              if (parts.isEmpty) return const SizedBox.shrink();
              return Card(
                margin: const EdgeInsets.only(top: 12),
                color: theme.colorScheme.tertiaryContainer,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Text(l.providerAlreadyExists),
                    ),
                    for (final p in parts)
                      ListTile(
                        key: Key('providerImport.existing.${p.id}'),
                        dense: true,
                        title: Text(p.name),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          final router = GoRouter.of(context);
                          Navigator.pop(context);
                          router.pushReplacement('/parts/${p.id}');
                        },
                      ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const Key('providerImport.category'),
            onPressed: _busy
                ? null
                : () async {
                    final pick = await showEntityPicker(
                      context,
                      title: l.filterCategory,
                      provider: categoriesProvider,
                      selected: _category,
                    );
                    if (pick != null && mounted) {
                      setState(() {
                        _categoryTouched = true;
                        _category = pick.entity;
                      });
                    }
                  },
            icon: const Icon(Icons.category_outlined),
            label: Align(
              alignment: Alignment.centerLeft,
              child: Text(_category?.fullPath ?? l.providerChooseCategory),
            ),
          ),
          if (r.category != null)
            Padding(
              padding: const EdgeInsets.only(top: 4, left: 4),
              child: Text(
                l.providerCategoryHint(r.category!),
                style: theme.textTheme.bodySmall,
              ),
            ),
          if (plan != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const Key('providerImport.newCategory'),
                onPressed: _busy ? null : () => _createCategory(plan),
                icon: const Icon(Icons.create_new_folder_outlined),
                label: Text(l.providerCreateCategory(plan.names.join(' > '))),
              ),
            ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            key: const Key('providerImport.location'),
            onPressed: _busy
                ? null
                : () async {
                    final pick = await showEntityPicker(
                      context,
                      title: l.filterLocation,
                      provider: storageLocationsProvider,
                      selected: _location,
                    );
                    if (pick != null && mounted) {
                      setState(() => _location = pick.entity);
                    }
                  },
            icon: const Icon(Icons.place_outlined),
            label: Align(
              alignment: Alignment.centerLeft,
              child: Text(_location?.fullPath ?? l.providerLocationOptional),
            ),
          ),
          if (_location != null) ...[
            const SizedBox(height: 12),
            TextField(
              key: const Key('providerImport.amount'),
              controller: _amount,
              enabled: !_busy,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              decoration: InputDecoration(labelText: l.amountLabel),
            ),
          ],
          if (error != null) ...[
            const SizedBox(height: 12),
            if (error is String)
              Text(error, style: TextStyle(color: theme.colorScheme.error))
            else if (error is ForbiddenFailure)
              Text(
                l.errorProviderForbidden,
                style: TextStyle(color: theme.colorScheme.error),
              )
            else
              ErrorBanner(error),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('providerImport.create'),
            onPressed: _busy ? null : _create,
            icon: _busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.add),
            label: Text(_busy ? l.providerCreating : l.providerCreate),
          ),
        ],
      ),
    );
  }
}

/// Neue Kategorie (ggf. mit mehreren Ebenen) anlegen; Name und
/// Oberkategorie sind aus der Anbieter-Kategorie vorbelegt.
class _NewCategoryDialog extends ConsumerStatefulWidget {
  const _NewCategoryDialog({required this.plan});
  final CategoryPlan plan;

  @override
  ConsumerState<_NewCategoryDialog> createState() => _NewCategoryDialogState();
}

class _NewCategoryDialogState extends ConsumerState<_NewCategoryDialog> {
  late final _name = TextEditingController(text: widget.plan.names.join(' > '));
  late EntityRef? _parent = widget.plan.parent;
  bool _busy = false;
  Object? _error;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final names = _name.text
        .split('>')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (names.isEmpty) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final created = await ref
          .read(providerImportRepositoryProvider)
          .createCategoryPath(
            names,
            parent: _parent,
            existing: ref.read(categoriesProvider).value ?? const [],
          );
      if (mounted) Navigator.pop(context, created);
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final error = _error;
    return AlertDialog(
      title: Text(l.newCategoryTitle),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              key: const Key('newCategory.name'),
              controller: _name,
              enabled: !_busy,
              decoration: InputDecoration(
                labelText: l.newCategoryName,
                helperText: l.newCategoryLevelsHint,
                helperMaxLines: 2,
              ),
            ),
            const SizedBox(height: 16),
            Text(l.newCategoryParent, style: theme.textTheme.labelMedium),
            const SizedBox(height: 4),
            OutlinedButton.icon(
              key: const Key('newCategory.parent'),
              onPressed: _busy
                  ? null
                  : () async {
                      final pick = await showEntityPicker(
                        context,
                        title: l.newCategoryParent,
                        provider: categoriesProvider,
                        selected: _parent,
                      );
                      if (pick != null && mounted) {
                        setState(() => _parent = pick.entity);
                      }
                    },
              icon: const Icon(Icons.account_tree_outlined),
              label: Align(
                alignment: Alignment.centerLeft,
                child: Text(_parent?.fullPath ?? l.newCategoryTopLevel),
              ),
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              Text(
                error is ForbiddenFailure
                    ? l.errorCategoryForbidden
                    : failureMessage(l, error),
                style: TextStyle(color: theme.colorScheme.error),
              ),
              if (error is! ForbiddenFailure && failureDetail(error) != null)
                Text(failureDetail(error)!, style: theme.textTheme.bodySmall),
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context),
          child: Text(l.cancelButton),
        ),
        FilledButton(
          key: const Key('newCategory.save'),
          onPressed: _busy ? null : _save,
          child: _busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l.newCategorySave),
        ),
      ],
    );
  }
}

/// Scanner, der den rohen Code zurückgibt (Händler-Tüten, EAN).
class _RawScanPage extends StatefulWidget {
  const _RawScanPage({required this.title});
  final String title;

  @override
  State<_RawScanPage> createState() => _RawScanPageState();
}

class _RawScanPageState extends State<_RawScanPage> {
  final _scanner = CodeScannerController();
  bool _done = false;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            tooltip: l.torch,
            icon: const Icon(Icons.flashlight_on_outlined),
            onPressed: () => _scanner.toggleTorch(),
          ),
        ],
      ),
      body: CodeScannerView(
        controller: _scanner,
        unavailableText: l.providerCameraUnavailable,
        onCode: (code) {
          if (_done) return;
          _done = true;
          Navigator.pop(context, code);
        },
      ),
    );
  }
}
