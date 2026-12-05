/// Kapselt die Filter-Syntax der Part-DB-API für `GET /api/parts`.
///
/// Verifiziert gegen Part-DB 2.15:
/// * Textfilter ohne `%` = exakter Treffer, mit `%…%` = enthält
///   (Groß-/Kleinschreibung egal).
/// * Entity-Filter: `category=4`; Suffix `++` schließt alle Unterelemente ein.
/// * Sortierung: `order[name]=asc`.
library;

enum PartTextField {
  name('name'),
  description('description'),
  manufacturerProductNumber('manufacturer_product_number'),
  ipn('ipn');

  const PartTextField(this.param);
  final String param;
}

class PartsQuery {
  const PartsQuery({
    this.text,
    this.textField = PartTextField.name,
    this.categoryId,
    this.storageLocationId,
    this.includeChildren = true,
    this.exact = false,
  });

  final String? text;
  final PartTextField textField;
  final int? categoryId;
  final int? storageLocationId;

  /// Unterkategorien / Unter-Lagerorte einbeziehen.
  final bool includeChildren;

  /// `true`: exakter Vergleich statt "enthält" (z. B. IPN-Barcode).
  final bool exact;

  Map<String, dynamic> toQueryParameters({
    required int page,
    required int itemsPerPage,
  }) {
    final suffix = includeChildren ? '++' : '';
    final t = text?.trim();
    return {
      'page': page,
      'itemsPerPage': itemsPerPage,
      'order[name]': 'asc',
      if (t != null && t.isNotEmpty) textField.param: exact ? t : '%$t%',
      if (categoryId != null) 'category': '$categoryId$suffix',
      if (storageLocationId != null)
        'storage_location': '$storageLocationId$suffix',
    };
  }
}
