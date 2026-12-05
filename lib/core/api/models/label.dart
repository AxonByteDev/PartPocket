/// Wofür ein Etikett erzeugt wird (Werte wie in der Part-DB-API).
enum LabelElementType {
  part('part'),
  partLot('part_lot'),
  storageLocation('storelocation');

  const LabelElementType(this.apiValue);
  final String apiValue;
}

/// Etikettenprofil aus Part-DB (Vorlage, Größe usw. liegen auf dem Server).
class LabelProfileRef {
  const LabelProfileRef({required this.id, required this.name});

  /// Die einfache JSON-Darstellung enthält keine ID; sie steckt in `@id`
  /// der JSON-LD-Antwort (`/api/label_profiles/1`).
  static LabelProfileRef? fromJsonLd(Object? json) {
    if (json is! Map) return null;
    final iri = json['@id'];
    final id = iri is String ? int.tryParse(iri.split('/').last) : null;
    if (id == null) return null;
    final name = json['name'];
    return LabelProfileRef(id: id, name: name is String ? name : '#$id');
  }

  final int id;
  final String name;
}
