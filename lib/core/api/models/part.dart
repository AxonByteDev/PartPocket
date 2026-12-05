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
  const MeasurementUnitRef({required this.name, this.unit, this.isInteger = false});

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

  String get _lowerTarget => (mediaUrl ?? name).toLowerCase().split('?').first;

  bool get isPdf => _lowerTarget.endsWith('.pdf') || name.toLowerCase().endsWith('.pdf');

  bool get looksLikeImage =>
      isPicture ??
      RegExp(r'\.(jpe?g|png|gif|webp|bmp|svg)$').hasMatch(_lowerTarget);

  /// Heuristik für "Datenblatt öffnen": PDF oder Name enthält
  /// "datasheet"/"datenblatt".
  bool get looksLikeDatasheet {
    final n = name.toLowerCase();
    return isPdf || n.contains('datasheet') || n.contains('datenblatt');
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

  /// Nur bei `GET /api/part_lots/{id}` gesetzt.
  final EntityRef? part;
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
  });

  factory Part.fromJson(Map<String, dynamic> json) {
    final lots = _list(json['partLots']).map(PartLot.fromJson).whereType<PartLot>().toList();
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
      totalInstock: _toDouble(json['total_instock']) ??
          lots.where((l) => !l.instockUnknown).fold<double>(0, (s, l) => s + l.amount),
      minAmount: _toDouble(json['minamount']) ?? 0,
      unit: MeasurementUnitRef.fromJson(json['partUnit']),
      lots: lots,
      attachments: _list(json['attachments'])
          .map(Attachment.fromJson)
          .whereType<Attachment>()
          .toList(),
      masterPicture: Attachment.fromJson(json['master_picture_attachment']),
      parameters: _list(json['parameters'])
          .map(PartParameter.fromJson)
          .whereType<PartParameter>()
          .toList(),
      favorite: json['favorite'] == true,
      needsReview: json['needs_review'] == true,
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

  /// Ohne Maßeinheit zählt Part-DB in Stück (ganzzahlig).
  bool get usesIntegerAmounts => unit == null || unit!.isInteger;

  /// Bild für Vorschau: Hauptbild, sonst erstes Bild-Attachment.
  Attachment? get previewPicture =>
      masterPicture ??
      attachments.where((a) => a.looksLikeImage).firstOrNull;

  Attachment? get datasheet =>
      attachments.where((a) => a.looksLikeDatasheet && a.mediaUrl != null).firstOrNull;

  bool get isBelowMinimum => minAmount > 0 && totalInstock < minAmount;
}
