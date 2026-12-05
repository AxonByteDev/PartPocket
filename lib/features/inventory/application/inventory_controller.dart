import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/api/models/part.dart';
import '../../../core/auth/session_controller.dart';
import '../data/inventory_repository.dart';

final inventoryStoreProvider = Provider<InventoryStore>(
  (ref) => SecureInventoryStore(),
);

final inventoryRepositoryProvider = Provider<InventoryRepository>((ref) {
  final api = ref.watch(partDbApiProvider);
  if (api == null) throw StateError('not logged in');
  return InventoryRepository(api, ref.watch(inventoryStoreProvider));
});

class InventoryState {
  const InventoryState({
    this.lots = const [],
    this.loading = false,
    this.error,
    this.fullStart,
    this.location,
    this.showCounted = false,
  });

  final List<PartLot> lots;
  final bool loading;
  final Object? error;

  /// Gesetzt, wenn eine Vollinventur läuft.
  final DateTime? fullStart;
  final EntityRef? location;

  /// Vollinventur: bereits gezählte trotzdem anzeigen.
  final bool showCounted;

  bool get fullMode => fullStart != null;

  List<PartLot> get _scoped => location == null
      ? lots
      : lots.where((l) => isInLocation(l, location!)).toList();

  /// Die anzuzeigende, sortierte Liste.
  List<PartLot> get visible {
    final scoped = _scoped;
    if (!fullMode) return sortForSpotCheck(scoped);
    final list = showCounted
        ? scoped
        : scoped.where((l) => !countedSince(l, fullStart!));
    return sortForFullInventory(list);
  }

  int get totalInScope => _scoped.length;
  int get countedInScope =>
      fullMode ? _scoped.where((l) => countedSince(l, fullStart!)).length : 0;

  InventoryState copyWith({
    List<PartLot>? lots,
    bool? loading,
    Object? error,
    bool clearError = false,
    DateTime? fullStart,
    bool clearFullStart = false,
    EntityRef? location,
    bool clearLocation = false,
    bool? showCounted,
  }) => InventoryState(
    lots: lots ?? this.lots,
    loading: loading ?? this.loading,
    error: clearError ? null : (error ?? this.error),
    fullStart: clearFullStart ? null : (fullStart ?? this.fullStart),
    location: clearLocation ? null : (location ?? this.location),
    showCounted: showCounted ?? this.showCounted,
  );
}

class InventoryController extends Notifier<InventoryState> {
  InventoryRepository get _repo => ref.read(inventoryRepositoryProvider);
  String? get _profileId =>
      ref.read(sessionControllerProvider).value?.session?.profile.id;

  @override
  InventoryState build() {
    if (ref.watch(partDbApiProvider) == null) return const InventoryState();
    Future.microtask(reload);
    return const InventoryState(loading: true);
  }

  Future<void> reload() async {
    state = state.copyWith(loading: true, clearError: true);
    try {
      final id = _profileId;
      final results = await Future.wait([
        _repo.loadLots(),
        if (id != null) _repo.fullInventoryStart(id),
      ]);
      state = state.copyWith(
        lots: results[0] as List<PartLot>,
        fullStart: results.length > 1 ? results[1] as DateTime? : null,
        clearFullStart: results.length < 2 || results[1] == null,
        loading: false,
      );
    } on Object catch (e) {
      state = state.copyWith(loading: false, error: e);
    }
  }

  Future<void> startFullInventory() async {
    // Auf Sekunden kürzen: Part-DB speichert das Zähldatum ohne Millisekunden.
    final t = DateTime.now();
    final now = t.subtract(
      Duration(milliseconds: t.millisecond, microseconds: t.microsecond),
    );
    final id = _profileId;
    if (id != null) await _repo.setFullInventoryStart(id, now);
    state = state.copyWith(fullStart: now, showCounted: false);
  }

  Future<void> finishFullInventory() async {
    final id = _profileId;
    if (id != null) await _repo.setFullInventoryStart(id, null);
    state = state.copyWith(clearFullStart: true);
  }

  void setLocation(EntityRef? location) => state = location == null
      ? state.copyWith(clearLocation: true)
      : state.copyWith(location: location);

  void setShowCounted(bool value) => state = state.copyWith(showCounted: value);

  /// Zählung speichern (bestätigt oder korrigiert) und Liste lokal anpassen.
  Future<PartLot> count(PartLot lot, double counted, {String? comment}) async {
    final updated = await _repo.count(lot, counted, comment: comment);
    state = state.copyWith(
      lots: [for (final l in state.lots) l.id == lot.id ? updated : l],
    );
    return updated;
  }
}

final inventoryProvider = NotifierProvider<InventoryController, InventoryState>(
  InventoryController.new,
);
