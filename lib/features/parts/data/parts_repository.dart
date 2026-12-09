import '../../../core/api/models/part.dart';
import '../../../core/api/partdb_api.dart';
import '../../../core/api/parts_query.dart';

/// Filter der Bauteilsuche (UI-Sicht).
class PartSearchFilter {
  const PartSearchFilter({this.text = '', this.category, this.storageLocation});

  final String text;
  final EntityRef? category;
  final EntityRef? storageLocation;

  bool get isEmpty =>
      text.trim().isEmpty && category == null && storageLocation == null;

  PartSearchFilter copyWith({
    String? text,
    EntityRef? category,
    bool clearCategory = false,
    EntityRef? storageLocation,
    bool clearStorageLocation = false,
  }) => PartSearchFilter(
    text: text ?? this.text,
    category: clearCategory ? null : (category ?? this.category),
    storageLocation: clearStorageLocation
        ? null
        : (storageLocation ?? this.storageLocation),
  );
}

/// Fortsetzungspunkt einer Suche: nächste Seite je Suchfeld
/// (fehlt ein Feld, ist es erschöpft).
class SearchCursor {
  const SearchCursor(this.nextPages);
  final Map<PartTextField, int> nextPages;
  bool get hasMore => nextPages.isNotEmpty;
}

class SearchBatch {
  const SearchBatch(this.items, this.cursor);
  final List<Part> items;
  final SearchCursor cursor;
}

enum StockChangeError {
  sameLocation,
  amountUnknown,
  insufficient,
  invalidAmount,

  /// Bestand ist nicht leer und darf deshalb nicht gelöscht werden.
  notEmpty,
}

class StockChangeException implements Exception {
  const StockChangeException(this.error, {this.available});
  final StockChangeError error;
  final double? available;

  @override
  String toString() => 'StockChangeException($error, available: $available)';
}

class PartsRepository {
  PartsRepository(this._api, {this.pageSize = 30});

  final PartDbApi _api;
  final int pageSize;

  PartDbApi get api => _api;

  /// Die API kennt keine ODER-Suche über mehrere Felder. Mit Suchtext wird
  /// deshalb parallel in Name, Beschreibung, Herstellernummer und IPN gesucht
  /// und das Ergebnis zusammengeführt (wie die Schnellsuche der Weboberfläche).
  static const textFields = [
    PartTextField.name,
    PartTextField.description,
    PartTextField.manufacturerProductNumber,
    PartTextField.ipn,
  ];

  SearchCursor initialCursor(PartSearchFilter filter) => SearchCursor({
    for (final f
        in filter.text.trim().isEmpty ? const [PartTextField.name] : textFields)
      f: 1,
  });

  /// Lädt die nächste Seite. [seenIds] enthält bereits angezeigte Bauteile
  /// (Duplikate über mehrere Suchfelder werden entfernt).
  Future<SearchBatch> search(
    PartSearchFilter filter,
    SearchCursor cursor, {
    Set<int> seenIds = const {},
  }) async {
    final text = filter.text.trim();
    final entries = cursor.nextPages.entries.toList();
    final pages = await Future.wait(
      entries.map(
        (e) => _api.getParts(
          PartsQuery(
            text: text.isEmpty ? null : text,
            textField: e.key,
            categoryId: filter.category?.id,
            storageLocationId: filter.storageLocation?.id,
          ),
          page: e.value,
          itemsPerPage: pageSize,
        ),
      ),
    );

    final next = <PartTextField, int>{};
    final seen = {...seenIds};
    final items = <Part>[];
    for (var i = 0; i < entries.length; i++) {
      if (pages[i].length >= pageSize) {
        next[entries[i].key] = entries[i].value + 1;
      }
      for (final p in pages[i]) {
        if (seen.add(p.id)) items.add(p);
      }
    }
    items.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return SearchBatch(items, SearchCursor(next));
  }

  Future<Part> getPart(int id) => _api.getPart(id);

  /// Bauteil samt Beständen in Part-DB löschen.
  Future<void> deletePart(int id) => _api.deletePart(id);

  Future<PartLot> getPartLot(int id) => _api.getPartLot(id);

  /// Entnimmt (negatives [delta]) oder fügt hinzu (positives [delta]).
  ///
  /// Der aktuelle Bestand wird unmittelbar vorher neu geladen, damit
  /// zwischenzeitliche Änderungen (z. B. am PC) nicht überschrieben werden.
  Future<PartLot> changeStock({
    required int lotId,
    required double delta,
    required bool integerOnly,
    String? comment,
  }) async {
    if (delta == 0 || delta.isNaN || delta.isInfinite) {
      throw const StockChangeException(StockChangeError.invalidAmount);
    }
    if (integerOnly && delta != delta.roundToDouble()) {
      throw const StockChangeException(StockChangeError.invalidAmount);
    }
    final lot = await _api.getPartLot(lotId);
    if (lot.instockUnknown) {
      throw const StockChangeException(StockChangeError.amountUnknown);
    }
    final newAmount = lot.amount + delta;
    if (newAmount < 0) {
      throw StockChangeException(
        StockChangeError.insufficient,
        available: lot.amount,
      );
    }
    return _api.updatePartLotAmount(lotId, newAmount, comment: comment);
  }

  /// Entfernt einen leeren Bestand aus dem Bauteil. Der Lagerort bleibt
  /// in Part-DB bestehen und ist danach für dieses Bauteil wieder frei.
  ///
  /// Der Bestand wird unmittelbar vorher neu geladen: Wurde er zwischenzeitlich
  /// (z. B. am PC) wieder aufgefüllt oder ist die Menge unbekannt, wird
  /// nichts gelöscht.
  Future<void> deleteEmptyLot(int lotId) async {
    final lot = await _api.getPartLot(lotId);
    if (lot.instockUnknown) {
      throw const StockChangeException(StockChangeError.amountUnknown);
    }
    if (lot.amount != 0) {
      throw StockChangeException(
        StockChangeError.notEmpty,
        available: lot.amount,
      );
    }
    await _api.deletePartLot(lotId);
  }

  /// Umlagern von [amount] aus Bestand [fromLotId] nach [target].
  ///
  /// - Gibt es dort schon einen Bestand dieses Bauteils, wird zuerst dort
  ///   hinzugefügt und danach an der Quelle abgezogen (wie "Verschieben" in
  ///   Part-DB).
  /// - Sonst wird der ganze Bestand verschoben bzw. bei einer Teilmenge ein
  ///   neuer Bestand angelegt.
  ///
  /// Gibt den Ziel-Bestand zurück.
  Future<PartLot> moveStock({
    required int partId,
    required int fromLotId,
    required EntityRef target,
    required double amount,
    required bool integerOnly,
    String? comment,
  }) async {
    if (amount <= 0 || amount.isNaN || amount.isInfinite) {
      throw const StockChangeException(StockChangeError.invalidAmount);
    }
    if (integerOnly && amount != amount.roundToDouble()) {
      throw const StockChangeException(StockChangeError.invalidAmount);
    }
    final (from, part) = await (
      _api.getPartLot(fromLotId),
      _api.getPart(partId),
    ).wait;
    if (from.storageLocation?.id == target.id) {
      throw const StockChangeException(StockChangeError.sameLocation);
    }
    if (from.instockUnknown) {
      throw const StockChangeException(StockChangeError.amountUnknown);
    }
    if (amount > from.amount + 1e-9) {
      throw StockChangeException(
        StockChangeError.insufficient,
        available: from.amount,
      );
    }
    final existing = part.lots
        .where(
          (l) =>
              l.id != from.id &&
              l.storageLocation?.id == target.id &&
              !l.instockUnknown,
        )
        .firstOrNull;

    if (existing != null) {
      final to = await _api.updatePartLotAmount(
        existing.id,
        existing.amount + amount,
        comment: comment,
      );
      await _api.updatePartLotAmount(
        from.id,
        from.amount - amount,
        comment: comment,
      );
      return to;
    }
    if ((amount - from.amount).abs() < 1e-9) {
      return _api.moveWholePartLot(from.id, target.id, comment: comment);
    }
    final created = await _api.createPartLot(
      partId: partId,
      storageLocationId: target.id,
      amount: amount,
      comment: comment,
    );
    await _api.updatePartLotAmount(
      from.id,
      from.amount - amount,
      comment: comment,
    );
    return created;
  }
}
