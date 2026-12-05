import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/api/models/part.dart';
import '../../../core/api/partdb_api.dart';

/// Merkt sich je Server, seit wann eine Vollinventur läuft.
abstract interface class InventoryStore {
  Future<DateTime?> loadFullInventoryStart(String profileId);
  Future<void> saveFullInventoryStart(String profileId, DateTime? start);
}

class SecureInventoryStore implements InventoryStore {
  SecureInventoryStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _storage;

  static String _key(String profileId) => 'inventory_start.$profileId';

  @override
  Future<DateTime?> loadFullInventoryStart(String profileId) async =>
      DateTime.tryParse(await _storage.read(key: _key(profileId)) ?? '');

  @override
  Future<void> saveFullInventoryStart(String profileId, DateTime? start) =>
      start == null
      ? _storage.delete(key: _key(profileId))
      : _storage.write(
          key: _key(profileId),
          value: start.toUtc().toIso8601String(),
        );
}

/// Wurde der Bestand seit [since] gezählt?
bool countedSince(PartLot lot, DateTime since) =>
    lot.lastStocktakeAt != null && !lot.lastStocktakeAt!.isBefore(since);

/// Bestände an [location] oder einem seiner Unter-Lagerorte.
bool isInLocation(PartLot lot, EntityRef location) {
  final l = lot.storageLocation;
  if (l == null) return false;
  return l.id == location.id || l.fullPath.startsWith('${location.fullPath} →');
}

int _byLocationThenName(PartLot a, PartLot b) {
  final la = a.storageLocation?.fullPath.toLowerCase() ?? '￿';
  final lb = b.storageLocation?.fullPath.toLowerCase() ?? '￿';
  final c = la.compareTo(lb);
  if (c != 0) return c;
  return (a.part?.name.toLowerCase() ?? '').compareTo(
    b.part?.name.toLowerCase() ?? '',
  );
}

/// Stichprobe: nie gezählte zuerst, dann am längsten nicht gezählte.
List<PartLot> sortForSpotCheck(Iterable<PartLot> lots) =>
    lots.toList()..sort((a, b) {
      final da = a.lastStocktakeAt, db = b.lastStocktakeAt;
      if (da == null && db != null) return -1;
      if (da != null && db == null) return 1;
      if (da != null && db != null && da != db) return da.compareTo(db);
      return _byLocationThenName(a, b);
    });

/// Vollinventur: nach Lagerort, damit man Kiste für Kiste zählen kann.
List<PartLot> sortForFullInventory(Iterable<PartLot> lots) =>
    lots.toList()..sort(_byLocationThenName);

class InventoryRepository {
  InventoryRepository(this._api, this._store);
  final PartDbApi _api;
  final InventoryStore _store;

  Future<List<PartLot>> loadLots() => _api.getAllPartLots();

  /// Vorschaubilder; Fehler sind nicht kritisch (Liste geht auch ohne).
  Future<Map<int, Attachment>> loadPictures() async {
    try {
      return await _api.getPartPictures();
    } on Object {
      return const {};
    }
  }

  Future<PartLot> count(
    PartLot lot,
    double counted, {
    String? comment,
    DateTime? at,
  }) async {
    if (counted < 0 || counted.isNaN) {
      throw ArgumentError.value(counted, 'counted');
    }
    final updated = await _api.stocktakePartLot(
      lot.id,
      counted,
      at: at ?? DateTime.now(),
      comment: comment,
    );
    return lot.mergedWith(updated);
  }

  Future<DateTime?> fullInventoryStart(String profileId) =>
      _store.loadFullInventoryStart(profileId);

  Future<void> setFullInventoryStart(String profileId, DateTime? start) =>
      _store.saveFullInventoryStart(profileId, start);
}
