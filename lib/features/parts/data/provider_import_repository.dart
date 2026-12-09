import '../../../core/api/models/info_provider.dart';
import '../../../core/api/models/part.dart';
import '../../../core/api/parts_query.dart';
import '../../../core/api/partdb_api.dart';

/// Mindestversion von Part-DB für `POST /api/info_providers/create_part`.
const minVersionCreateFromProvider = '2.21.0';

/// Bauteile über Hersteller-/Händlerdaten anlegen („Info-Provider“).
///
/// Die Anbieter (DigiKey, Mouser, LCSC …) fragt nur der Part-DB-Server ab;
/// die App spricht ausschließlich mit dem eigenen Server.
class ProviderImportRepository {
  ProviderImportRepository(this._api);
  final PartDbApi _api;

  Future<List<InfoProvider>> providers() => _api.getInfoProviders();

  /// Sucht bei [providers] (Schlüssel wie „mouser“). Die App gibt die
  /// Anbieter immer mit: Ohne sie nimmt Part-DB die „Standard-Suchanbieter“
  /// aus den Systemeinstellungen und meldet einen Fehler, wenn dort keine
  /// festgelegt sind.
  ///
  /// Jeder Anbieter wird einzeln (gleichzeitig) gefragt: Fragt man Part-DB
  /// nach mehreren auf einmal und einer davon scheitert (z. B. TME mit
  /// HTTP 500 bei einer Mouser-Nummer), bricht die ganze Suche ab. So werden
  /// fehlerhafte Anbieter übersprungen. Scheitern alle, wird der erste Fehler
  /// weitergegeben.
  Future<ProviderSearchOutcome> search(
    String keyword, {
    List<String>? providers,
  }) async {
    if (providers == null || providers.length <= 1) {
      return ProviderSearchOutcome(
        await _api.searchInfoProviders(keyword, providers: providers),
      );
    }
    final each = await Future.wait(
      providers.map((p) async {
        try {
          return (p, await _api.searchInfoProviders(keyword, providers: [p]));
        } on Object catch (e) {
          return (p, e);
        }
      }),
    );
    final results = <ProviderSearchResult>[];
    final failures = <String, Object>{};
    for (final (key, value) in each) {
      if (value is List<ProviderSearchResult>) {
        results.addAll(value);
      } else {
        failures[key] = value;
      }
    }
    if (failures.length == providers.length) throw failures.values.first;
    return ProviderSearchOutcome(results, failures: failures);
  }

  /// Legt die Ebenen [names] nacheinander unter [parent] an und liefert
  /// die unterste Kategorie. Ebenen, die es unter derselben Oberkategorie
  /// schon gibt ([existing], Name ohne Groß-/Kleinschreibung), werden
  /// wiederverwendet – angelegt wird nur, was fehlt.
  Future<EntityRef> createCategoryPath(
    List<String> names, {
    EntityRef? parent,
    List<EntityRef> existing = const [],
  }) async {
    if (names.isEmpty) throw ArgumentError('names must not be empty');
    var current = parent;
    for (final name in names) {
      final parentId = current?.id;
      final found = existing
          .where(
            (c) =>
                c.parentId == parentId &&
                c.name.trim().toLowerCase() == name.toLowerCase(),
          )
          .firstOrNull;
      current =
          found ?? await _api.createCategory(name: name, parentId: parentId);
    }
    return current!;
  }

  /// Bauteile mit genau dieser Herstellernummer, die es schon gibt.
  Future<List<Part>> existingParts(ProviderSearchResult result) async {
    final mpn = result.mpn;
    if (mpn == null) return const [];
    return _api.getParts(
      PartsQuery(
        text: mpn,
        textField: PartTextField.manufacturerProductNumber,
        exact: true,
      ),
      itemsPerPage: 5,
    );
  }

  /// Legt das Bauteil an und – wenn [location] gesetzt ist – gleich einen
  /// Bestand mit [amount]. Liefert die ID des neuen Bauteils.
  Future<int> create(
    ProviderSearchResult result, {
    required EntityRef category,
    EntityRef? location,
    double amount = 0,
  }) async {
    final partId = await _api.createPartFromInfoProvider(
      providerKey: result.providerKey,
      providerId: result.providerId,
      categoryId: category.id,
    );
    if (location != null) {
      try {
        await _api.createPartLot(
          partId: partId,
          storageLocationId: location.id,
          amount: amount,
        );
      } on Object catch (e) {
        throw LotAfterCreateFailure(partId, e);
      }
    }
    return partId;
  }
}

/// Treffer aller Anbieter; [failures] = übersprungene Anbieter mit Fehler.
class ProviderSearchOutcome {
  const ProviderSearchOutcome(this.results, {this.failures = const {}});
  final List<ProviderSearchResult> results;
  final Map<String, Object> failures;
}

/// Was für eine neue Kategorie angelegt werden müsste.
class CategoryPlan {
  const CategoryPlan({this.parent, required this.names});

  /// Vorhandene Oberkategorie, unter der angelegt wird (`null` = oberste
  /// Ebene bzw. vom Nutzer zu wählen).
  final EntityRef? parent;

  /// Fehlende Ebenen von oben nach unten, z. B. `['Resistors', 'SMD']`.
  final List<String> names;
}

List<String> _categorySegments(String providerCategory) => providerCategory
    .split(RegExp(r'\s*(?:->|>|→|\|)\s*'))
    .map((s) => s.trim())
    .where((s) => s.isNotEmpty)
    .toList();

/// Plan für die Anbieter-Kategorie, wenn es sie noch nicht gibt: Die
/// tiefste Ebene, die eindeutig schon existiert, wird Oberkategorie; alle
/// Ebenen darunter fehlen. `null`, wenn es die Kategorie schon gibt oder
/// der Anbieter keine nennt.
CategoryPlan? planCategory(String? providerCategory, List<EntityRef> all) {
  if (providerCategory == null) return null;
  final segments = _categorySegments(providerCategory);
  if (segments.isEmpty) return null;
  if (suggestCategory(providerCategory, all) case final hit?
      when hit.name.trim().toLowerCase() == segments.last.toLowerCase()) {
    return null; // unterste Ebene gibt es schon
  }
  for (var i = segments.length - 2; i >= 0; i--) {
    final hits = all
        .where((c) => c.name.trim().toLowerCase() == segments[i].toLowerCase())
        .toList();
    if (hits.length == 1) {
      return CategoryPlan(parent: hits.single, names: segments.sublist(i + 1));
    }
  }
  return CategoryPlan(names: segments);
}

/// Bauteil wurde angelegt, der Bestand aber nicht.
class LotAfterCreateFailure implements Exception {
  const LotAfterCreateFailure(this.partId, this.cause);
  final int partId;
  final Object cause;

  @override
  String toString() => 'LotAfterCreateFailure($partId, $cause)';
}

/// Schlägt eine Part-DB-Kategorie zur Anbieter-Kategorie vor (z. B.
/// „Resistors > Chip Resistor - Surface Mount“): Der tiefste Abschnitt, der
/// genau einer Kategorie entspricht (Name, Groß-/Kleinschreibung egal).
/// Ebenen werden an „->“ (DigiKey, LCSC), „>“, „→“ und „|“ getrennt, nicht
/// an „/“ (Mouser hat Kategorien wie „AC/DC Converters“). Mouser und TME
/// liefern über Part-DB nur die unterste Ebene.
EntityRef? suggestCategory(String? providerCategory, List<EntityRef> all) {
  if (providerCategory == null) return null;
  for (final seg in _categorySegments(providerCategory).reversed) {
    final hits = all
        .where((c) => c.name.trim().toLowerCase() == seg.toLowerCase())
        .toList();
    if (hits.length == 1) return hits.single;
  }
  return null;
}

/// Suchbegriff aus einem gescannten Händler-Barcode.
///
/// * ECIA/ISO 15434 (DataMatrix auf DigiKey-, Mouser-, Farnell-Tüten):
///   Feld `1P` = Herstellernummer.
/// * LCSC-QR-Code `{pbn:…,on:…,pc:C2040,pm:RP2040,qty:10}`: `pm` =
///   Herstellernummer, sonst `pc` = LCSC-Nummer.
/// * Alles andere (z. B. EAN) unverändert.
String keywordFromVendorBarcode(String raw) {
  final text = raw.trim();
  if (text.startsWith('[)>')) {
    final fields = text.split(RegExp('[\u001d\u001e\u0004]'));
    for (final f in fields) {
      if (f.startsWith('1P') && f.length > 2) return f.substring(2).trim();
    }
  }
  if (text.startsWith('{') && text.contains('pc:')) {
    String? field(String key) =>
        RegExp('(?:^|[{,])$key:([^,}]+)').firstMatch(text)?.group(1)?.trim();
    return field('pm') ?? field('pc') ?? text;
  }
  return text;
}
