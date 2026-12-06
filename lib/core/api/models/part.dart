/// Modelle für Bauteile, Bestände, Lagerorte usw.
///
/// Von Hand geschrieben statt aus der OpenAPI-Spezifikation generiert: Die
/// Spezifikation von Part-DB 2.15 beschreibt eingebettete Objekte nur
/// teilweise (z. B. `Parameter-Read` = nur `name`/`id`, die echte Antwort
/// enthält `formatted`, `value_typical`, …). Die Parser sind deshalb tolerant
/// und werden gegen echte Antworten getestet (test/fixtures).
library;

double? _toDouble(Object? v) => switch (v) {
  num n => n.toDouble(),
  String s => double.tryParse(s),
  _ => null,
};

String _str(Object? v) => v is String ? v : '';

String? _strOrNull(Object? v) => v is String && v.isNotEmpty ? v : null;

Map<String, dynamic>? _map(Object? v) =>
    v is Map ? v.cast<String, dynamic>() : null;

List<Map<String, dynamic>> _list(Object? v) => v is List
    ? v.whereType<Map>().map((e) => e.cast<String, dynamic>()).toList()
    : const [];

/// Referenz auf eine Struktur-Entität (Kategorie, Lagerort, Hersteller …).
class EntityRef {
  const EntityRef({required this.id, required this.name, String? fullPath})
    : fullPath = fullPath ?? name;

  static EntityRef? fromJson(Object? json) {
    final m = _map(json);
    final id = m?['id'];
    if (m == null || id is! int) return null;
    return EntityRef(
      id: id,
      name: _str(m['name']),
      fullPath: _strOrNull(m['full_path']),
    );
  }

  final int id;
  final String name;

  /// z. B. "Passive Bauteile → Widerstände → SMD"
  final String fullPath;

  @override
  bool operator ==(Object other) => other is EntityRef && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// Maßeinheit eines Bauteils. `null` am Bauteil bedeutet "Stück" (ganzzahlig).
class MeasurementUnitRef {
  const MeasurementUnitRef({
    required this.name,
    this.unit,
    this.isInteger = false,
  });

  static MeasurementUnitRef? fromJson(Object? json) {
    final m = _map(json);
    if (m == null) return null;
    return MeasurementUnitRef(
      name: _str(m['name']),
      unit: _strOrNull(m['unit']),
      isInteger: m['is_integer'] == true,
    );
  }

  final String name;
  final String? unit;
  final bool isInteger;
}

class Attachment {
  const Attachment({
    required this.id,
    required this.name,
    this.mediaUrl,
    this.thumbnailUrl,
    this.isPicture,
    this.originalPath,
  });

  static Attachment? fromJson(Object? json) {
    final m = _map(json);
    final id = m?['id'];
    if (m == null || id is! int) return null;
    return Attachment(
      id: id,
      name: _str(m['name']),
      mediaUrl: _strOrNull(m['media_url']),
      thumbnailUrl: _strOrNull(m['thumbnail_url']),
      isPicture: m['picture'] is bool ? m['picture'] as bool : null,
      originalPath:
          _strOrNull(m['internal_path']) ?? _strOrNull(m['external_path']),
    );
  }

  final int id;
  final String name;

  /// Absolut (extern) oder relativ zum Server (`/media/…`). `null` z. B. bei
  /// privaten Anhängen, die nur mit Browser-Sitzung abrufbar sind.
  final String? mediaUrl;
  final String? thumbnailUrl;

  /// Nur gesetzt, wenn der Server es mitliefert.
  final bool? isPicture;

  /// Pfad der Originaldatei (intern oder extern), für die Dateiendung.
  final String? originalPath;

  Iterable<String> get _targets => [
    ?mediaUrl,
    ?originalPath,
    name,
  ].map((t) => t.toLowerCase().split('?').first.split('#').first);

  /// PDF laut Dateiendung (Name, Medien- oder Originalpfad). Namen und
  /// Anhangstypen sind frei wählbar; ob es wirklich ein PDF ist, prüft der
  /// Viewer anhand des Inhalts.
  bool get isPdf => _targets.any((t) => t.endsWith('.pdf'));

  /// Bild: Part-DB meldet das selbst (`picture`), sonst Dateiendung.
  bool get looksLikeImage =>
      isPicture ??
      _targets.any(
        (t) => RegExp(r'\.(jpe?g|png|gif|webp|bmp|svg|heic|avif)$').hasMatch(t),
      );

  /// Kandidat für "Datenblatt öffnen": ein PDF, sonst ein Name mit
  /// "datasheet"/"datenblatt".
  bool get looksLikeDatasheet {
    final n = name.toLowerCase();
    return isPdf ||
        n.contains('datasheet') ||
        n.contains('data sheet') ||
        n.contains('datenblatt');
  }
}

class PartParameter {
  const PartParameter({
    required this.id,
    required this.name,
    required this.formatted,
    this.group = '',
    this.symbol = '',
  });

  static PartParameter? fromJson(Object? json) {
    final m = _map(json);
    final id = m?['id'];
    if (m == null || id is! int) return null;
    var formatted = _str(m['formatted']);
    if (formatted.isEmpty) {
      // Fallback, falls der Server kein "formatted" liefert.
      final value = m['value_typical'] ?? m['value_min'] ?? m['value_max'];
      formatted = [
        if (value != null) '$value',
        _str(m['unit']),
        _str(m['value_text']),
      ].where((s) => s.isNotEmpty).join(' ');
    }
    return PartParameter(
      id: id,
      name: _str(m['name']),
      formatted: formatted,
      group: _str(m['group']),
      symbol: _str(m['symbol']),
    );
  }

  final int id;
  final String name;
  final String formatted;
  final String group;
  final String symbol;
}

/// Ein Bestand eines Bauteils an einem Lagerort (Part-DB "Part lot").
class PartLot {
  const PartLot({
    required this.id,
    required this.amount,
    this.storageLocation,
    this.description = '',
    this.comment = '',
    this.instockUnknown = false,
    this.needsRefill = false,
    this.expirationDate,
    this.part,
    this.userBarcode,
    this.lastStocktakeAt,
    this.owner,
  });

  static PartLot? fromJson(Object? json) {
    final m = _map(json);
    final id = m?['id'];
    if (m == null || id is! int) return null;
    return PartLot(
      id: id,
      amount: _toDouble(m['amount']) ?? 0,
      storageLocation: EntityRef.fromJson(m['storage_location']),
      description: _str(m['description']),
      comment: _str(m['comment']),
      instockUnknown: m['instock_unknown'] == true,
      needsRefill: m['needs_refill'] == true,
      expirationDate: DateTime.tryParse(_str(m['expiration_date'])),
      part: EntityRef.fromJson(m['part']),
      userBarcode: _strOrNull(m['user_barcode']),
      lastStocktakeAt: DateTime.tryParse(_str(m['last_stocktake_at'])),
      owner: EntityRef.fromJson(m['owner']),
    );
  }

  final int id;
  final double amount;
  final EntityRef? storageLocation;
  final String description;
  final String comment;
  final bool instockUnknown;
  final bool needsRefill;
  final DateTime? expirationDate;

  /// Nur bei `/api/part_lots` gesetzt (nicht innerhalb eines Bauteils).
  final EntityRef? part;
  final String? userBarcode;
  final DateTime? lastStocktakeAt;
  final EntityRef? owner;

  /// Für lokale Aktualisierung nach der Inventur (Server liefert ggf. nicht
  /// alle Felder, z. B. `part`, zurück).
  PartLot mergedWith(PartLot server) => PartLot(
    id: id,
    amount: server.amount,
    storageLocation: server.storageLocation ?? storageLocation,
    description: server.description,
    comment: server.comment,
    instockUnknown: server.instockUnknown,
    needsRefill: server.needsRefill,
    expirationDate: server.expirationDate,
    part: server.part ?? part,
    userBarcode: server.userBarcode,
    lastStocktakeAt: server.lastStocktakeAt ?? lastStocktakeAt,
    owner: server.owner ?? owner,
  );

  bool isExpired(DateTime now) =>
      expirationDate != null && expirationDate!.isBefore(now);
}

/// Staffelpreis eines Lieferanten.
class PriceDetail {
  const PriceDetail({
    required this.minQuantity,
    required this.pricePerUnit,
    this.currencyIso,
  });

  static PriceDetail? fromJson(Object? json) {
    final m = _map(json);
    if (m == null) return null;
    final perUnit =
        _toDouble(m['price_per_unit']) ??
        () {
          final price = _toDouble(m['price']);
          final qty = _toDouble(m['price_related_quantity']) ?? 1;
          return price == null || qty == 0 ? null : price / qty;
        }();
    if (perUnit == null) return null;
    final currency = _map(m['currency']);
    return PriceDetail(
      minQuantity: _toDouble(m['min_discount_quantity']) ?? 1,
      pricePerUnit: perUnit,
      // null = Basiswährung der Instanz (siehe /api/info base_currency)
      currencyIso:
          _strOrNull(m['currency_iso_code']) ??
          _strOrNull(currency?['iso_code']),
    );
  }

  final double minQuantity;
  final double pricePerUnit;
  final String? currencyIso;
}

/// Bezugsquelle (Part-DB "Orderdetail").
class OrderDetail {
  const OrderDetail({
    required this.id,
    this.supplier,
    this.supplierPartNumber = '',
    this.url,
    this.obsolete = false,
    this.pricesIncludeVat,
    this.prices = const [],
  });

  static OrderDetail? fromJson(Object? json) {
    final m = _map(json);
    final id = m?['id'];
    if (m == null || id is! int) return null;
    final prices =
        _list(
            m['pricedetails'],
          ).map(PriceDetail.fromJson).whereType<PriceDetail>().toList()
          ..sort((a, b) => a.minQuantity.compareTo(b.minQuantity));
    return OrderDetail(
      id: id,
      supplier: EntityRef.fromJson(m['supplier']),
      supplierPartNumber: _str(m['supplierpartnr']),
      url: _strOrNull(m['supplier_product_url']),
      obsolete: m['obsolete'] == true,
      pricesIncludeVat: m['prices_includes_vat'] is bool
          ? m['prices_includes_vat'] as bool
          : null,
      prices: prices,
    );
  }

  final int id;
  final EntityRef? supplier;
  final String supplierPartNumber;
  final String? url;
  final bool obsolete;
  final bool? pricesIncludeVat;
  final List<PriceDetail> prices;

  /// Nur eingebettete Referenz ohne Inhalt (wie in der Bauteilliste).
  bool get isEmpty =>
      supplier == null && supplierPartNumber.isEmpty && prices.isEmpty;
}

/// Woher die Daten stammen (Info-Provider wie Mouser, LCSC …).
class ProviderReference {
  const ProviderReference({
    required this.providerKey,
    this.providerId,
    this.url,
    this.lastUpdated,
  });

  static ProviderReference? fromJson(Object? json) {
    final m = _map(json);
    final key = _strOrNull(m?['provider_key']);
    if (m == null || key == null) return null;
    return ProviderReference(
      providerKey: key,
      providerId: _strOrNull(m['provider_id']),
      url: _strOrNull(m['provider_url']),
      lastUpdated: DateTime.tryParse(_str(m['last_updated'])),
    );
  }

  final String providerKey;
  final String? providerId;
  final String? url;
  final DateTime? lastUpdated;
}

/// Herstellungsstatus laut Part-DB (`manufacturing_status`).
enum ManufacturingStatus {
  announced,
  active,
  nrfnd,
  eol,
  discontinued;

  static ManufacturingStatus? parse(Object? v) =>
      ManufacturingStatus.values.where((s) => s.name == v).firstOrNull;
}

class Part {
  const Part({
    required this.id,
    required this.name,
    this.description = '',
    this.comment = '',
    this.category,
    this.footprint,
    this.manufacturer,
    this.manufacturerProductNumber = '',
    this.ipn,
    this.tags = '',
    this.totalInstock = 0,
    this.minAmount = 0,
    this.unit,
    this.lots = const [],
    this.attachments = const [],
    this.masterPicture,
    this.parameters = const [],
    this.favorite = false,
    this.needsReview = false,
    this.mass,
    this.gtin,
    this.manufacturingStatus,
    this.manufacturerProductUrl,
    this.customState,
    this.providerReference,
    this.orderDetails = const [],
    this.addedDate,
    this.lastModified,
  });

  factory Part.fromJson(Map<String, dynamic> json) {
    final lots = _list(
      json['partLots'],
    ).map(PartLot.fromJson).whereType<PartLot>().toList();
    return Part(
      id: json['id'] as int,
      name: _str(json['name']),
      description: _str(json['description']),
      comment: _str(json['comment']),
      category: EntityRef.fromJson(json['category']),
      footprint: EntityRef.fromJson(json['footprint']),
      manufacturer: EntityRef.fromJson(json['manufacturer']),
      manufacturerProductNumber: _str(json['manufacturer_product_number']),
      ipn: _strOrNull(json['ipn']),
      tags: _str(json['tags']),
      totalInstock:
          _toDouble(json['total_instock']) ??
          lots
              .where((l) => !l.instockUnknown)
              .fold<double>(0, (s, l) => s + l.amount),
      minAmount: _toDouble(json['minamount']) ?? 0,
      unit: MeasurementUnitRef.fromJson(json['partUnit']),
      lots: lots,
      attachments: _list(
        json['attachments'],
      ).map(Attachment.fromJson).whereType<Attachment>().toList(),
      masterPicture: Attachment.fromJson(json['master_picture_attachment']),
      parameters: _list(
        json['parameters'],
      ).map(PartParameter.fromJson).whereType<PartParameter>().toList(),
      favorite: json['favorite'] == true,
      needsReview: json['needs_review'] == true,
      mass: _toDouble(json['mass']),
      gtin: _strOrNull(json['gtin']),
      manufacturingStatus: ManufacturingStatus.parse(
        json['manufacturing_status'],
      ),
      manufacturerProductUrl: _strOrNull(json['manufacturer_product_url']),
      customState: EntityRef.fromJson(json['partCustomState']),
      providerReference: ProviderReference.fromJson(json['providerReference']),
      orderDetails: _list(json['orderdetails'])
          .map(OrderDetail.fromJson)
          .whereType<OrderDetail>()
          .where((o) => !o.isEmpty)
          .toList(),
      addedDate: DateTime.tryParse(_str(json['addedDate'])),
      lastModified: DateTime.tryParse(_str(json['lastModified'])),
    );
  }

  final int id;
  final String name;
  final String description;
  final String comment;
  final EntityRef? category;
  final EntityRef? footprint;
  final EntityRef? manufacturer;
  final String manufacturerProductNumber;
  final String? ipn;
  final String tags;
  final double totalInstock;
  final double minAmount;
  final MeasurementUnitRef? unit;
  final List<PartLot> lots;
  final List<Attachment> attachments;
  final Attachment? masterPicture;
  final List<PartParameter> parameters;
  final bool favorite;
  final bool needsReview;

  /// Gewicht einer Einheit in Gramm.
  final double? mass;
  final String? gtin;
  final ManufacturingStatus? manufacturingStatus;
  final String? manufacturerProductUrl;
  final EntityRef? customState;
  final ProviderReference? providerReference;
  final List<OrderDetail> orderDetails;
  final DateTime? addedDate;
  final DateTime? lastModified;

  List<String> get tagList =>
      tags.split(',').map((t) => t.trim()).where((t) => t.isNotEmpty).toList();

  /// Ohne Maßeinheit zählt Part-DB in Stück (ganzzahlig).
  bool get usesIntegerAmounts => unit == null || unit!.isInteger;

  /// Bild für Vorschau: Hauptbild, sonst erstes Bild-Attachment.
  Attachment? get previewPicture =>
      masterPicture ?? attachments.where((a) => a.looksLikeImage).firstOrNull;

  /// Erst PDFs, deren Name nach Datenblatt klingt, dann irgendein PDF,
  /// dann Namen wie "Datasheet" ohne PDF-Endung.
  Attachment? get datasheet {
    final open = attachments.where(
      (a) => a.mediaUrl != null && !a.looksLikeImage,
    );
    final named = RegExp(r'data ?sheet|datenblatt', caseSensitive: false);
    return open.where((a) => a.isPdf && named.hasMatch(a.name)).firstOrNull ??
        open.where((a) => a.isPdf).firstOrNull ??
        open.where((a) => a.looksLikeDatasheet).firstOrNull;
  }

  bool get isBelowMinimum => minAmount > 0 && totalInstock < minAmount;
}
