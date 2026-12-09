import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/api/models/part.dart';
import '../../../core/api/models/partdb_info.dart';
import '../data/parts_repository.dart';

final partsRepositoryProvider = Provider<PartsRepository>((ref) {
  final api = ref.watch(partDbApiProvider);
  if (api == null) throw StateError('not logged in');
  return PartsRepository(api);
});

/// Alle Kategorien (für den Filter), sortiert nach vollem Pfad.
final categoriesProvider = FutureProvider<List<EntityRef>>(
  (ref) => ref.watch(partsRepositoryProvider).api.getAllCategories(),
);

/// Alle Lagerorte (für den Filter), sortiert nach vollem Pfad.
final storageLocationsProvider = FutureProvider<List<EntityRef>>(
  (ref) => ref.watch(partsRepositoryProvider).api.getAllStorageLocations(),
);

/// Infos zur Instanz (u. a. Basiswährung für Preise), einmal je Sitzung.
final partDbInfoProvider = FutureProvider<PartDbInfo>(
  (ref) => ref.watch(partsRepositoryProvider).api.getInfo(),
);

final partDetailProvider = FutureProvider.autoDispose.family<Part, int>(
  (ref, id) => ref.watch(partsRepositoryProvider).getPart(id),
);

class PartSearchState {
  const PartSearchState({
    this.filter = const PartSearchFilter(),
    this.items = const [],
    this.cursor,
    this.loading = false,
    this.loadingMore = false,
    this.error,
  });

  final PartSearchFilter filter;
  final List<Part> items;
  final SearchCursor? cursor;
  final bool loading;
  final bool loadingMore;
  final Object? error;

  bool get hasMore => cursor?.hasMore ?? false;

  PartSearchState copyWith({
    PartSearchFilter? filter,
    List<Part>? items,
    SearchCursor? cursor,
    bool? loading,
    bool? loadingMore,
    Object? error,
    bool clearError = false,
  }) => PartSearchState(
    filter: filter ?? this.filter,
    items: items ?? this.items,
    cursor: cursor ?? this.cursor,
    loading: loading ?? this.loading,
    loadingMore: loadingMore ?? this.loadingMore,
    error: clearError ? null : (error ?? this.error),
  );
}

class PartSearchController extends Notifier<PartSearchState> {
  int _generation = 0;

  PartsRepository get _repo => ref.read(partsRepositoryProvider);

  @override
  PartSearchState build() {
    // Neu aufbauen, wenn sich die Sitzung (Server/Benutzer) ändert.
    if (ref.watch(partDbApiProvider) == null) return const PartSearchState();
    Future.microtask(refresh);
    return const PartSearchState(loading: true);
  }

  void setText(String text) {
    if (text.trim() == state.filter.text.trim()) return;
    _apply(state.filter.copyWith(text: text));
  }

  void setCategory(EntityRef? category) => _apply(
    category == null
        ? state.filter.copyWith(clearCategory: true)
        : state.filter.copyWith(category: category),
  );

  void setStorageLocation(EntityRef? location) => _apply(
    location == null
        ? state.filter.copyWith(clearStorageLocation: true)
        : state.filter.copyWith(storageLocation: location),
  );

  /// Zeigt alle Bauteile einer Kategorie.
  void showCategory(EntityRef category) =>
      _apply(PartSearchFilter(category: category));

  /// Zeigt alle Bauteile eines Lagerorts (z. B. nach Etiketten-Scan).
  void showStorageLocation(EntityRef location) =>
      _apply(PartSearchFilter(storageLocation: location));

  void _apply(PartSearchFilter filter) {
    state = state.copyWith(filter: filter);
    refresh();
  }

  Future<void> refresh() async {
    final gen = ++_generation;
    final filter = state.filter;
    state = PartSearchState(filter: filter, loading: true);
    try {
      final batch = await _repo.search(filter, _repo.initialCursor(filter));
      if (gen != _generation) return;
      state = PartSearchState(
        filter: filter,
        items: batch.items,
        cursor: batch.cursor,
      );
    } on Object catch (e) {
      if (gen != _generation) return;
      state = PartSearchState(filter: filter, error: e);
    }
  }

  /// Ersetzt ein Bauteil in der Ergebnisliste (z. B. nach Bestandsänderung),
  /// ohne Filter oder Scrollposition zu verlieren.
  void updatePart(Part part) {
    final i = state.items.indexWhere((p) => p.id == part.id);
    if (i < 0) return;
    state = state.copyWith(items: [...state.items]..[i] = part);
  }

  /// Entfernt ein gelöschtes Bauteil aus der Ergebnisliste.
  void removePart(int id) {
    if (!state.items.any((p) => p.id == id)) return;
    state = state.copyWith(
      items: state.items.where((p) => p.id != id).toList(),
    );
  }

  Future<void> loadMore() async {
    final cursor = state.cursor;
    if (state.loading ||
        state.loadingMore ||
        cursor == null ||
        !cursor.hasMore) {
      return;
    }
    final gen = _generation;
    state = state.copyWith(loadingMore: true, clearError: true);
    try {
      final batch = await _repo.search(
        state.filter,
        cursor,
        seenIds: state.items.map((p) => p.id).toSet(),
      );
      if (gen != _generation) return;
      state = state.copyWith(
        items: [...state.items, ...batch.items],
        cursor: batch.cursor,
        loadingMore: false,
      );
    } on Object catch (e) {
      if (gen != _generation) return;
      state = state.copyWith(loadingMore: false, error: e);
    }
  }
}

final partSearchProvider =
    NotifierProvider<PartSearchController, PartSearchState>(
      PartSearchController.new,
    );
