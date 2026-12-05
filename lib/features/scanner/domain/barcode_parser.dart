/// Erkennung der Part-DB-Etikettenformate.
///
/// 1:1 nach `BarcodeScanHelper::parseInternalBarcode()` aus Part-DB
/// (src/Services/LabelSystem/BarcodeScanner/BarcodeScanHelper.php):
/// * QR-Code-URL `…/scan/{part|lot|location}/{id}`
/// * Code39 `P0001`, `L0001`, `S0001` (Präfix + mind. 4 Ziffern)
/// * Entwicklungsformat `L-000001`
/// * Altes Lagerort-Format `$L00336`
/// * Alte EAN8-Bauteil-Etiketten `0000123(4)`
library;

sealed class ScanTarget {
  const ScanTarget(this.id);
  final int id;
}

class PartTarget extends ScanTarget {
  const PartTarget(super.id);
  @override
  bool operator ==(Object other) => other is PartTarget && other.id == id;
  @override
  int get hashCode => Object.hash('part', id);
  @override
  String toString() => 'PartTarget($id)';
}

class PartLotTarget extends ScanTarget {
  const PartLotTarget(super.id);
  @override
  bool operator ==(Object other) => other is PartLotTarget && other.id == id;
  @override
  int get hashCode => Object.hash('lot', id);
  @override
  String toString() => 'PartLotTarget($id)';
}

class StorageLocationTarget extends ScanTarget {
  const StorageLocationTarget(super.id);
  @override
  bool operator ==(Object other) => other is StorageLocationTarget && other.id == id;
  @override
  int get hashCode => Object.hash('location', id);
  @override
  String toString() => 'StorageLocationTarget($id)';
}

ScanTarget? _fromPrefix(String prefix, int id) => switch (prefix) {
      'P' => PartTarget(id),
      'L' => PartLotTarget(id),
      'S' => StorageLocationTarget(id),
      _ => null,
    };

ScanTarget? _fromQrType(String type, int id) => switch (type.toLowerCase()) {
      'part' => PartTarget(id),
      'lot' => PartLotTarget(id),
      'location' => StorageLocationTarget(id),
      _ => null,
    };

final _qrUrl = RegExp(r'^https?://.*/scan/(\w+)/(\d+)/?$');
final _code39 = RegExp(r'^([A-Z])(\d{4,})$');
final _devFormat = RegExp(r'^(\w)-(\d{6,})$');
final _legacyLocation = RegExp(r'^\$L(\d{5,})$');
final _legacyEan8 = RegExp(r'^(\d{7})\d?$');

/// Liefert das Ziel eines Part-DB-eigenen Barcodes oder `null`, wenn es kein
/// internes Format ist (dann ggf. Benutzer-Barcode / IPN per API prüfen).
ScanTarget? parseInternalBarcode(String raw) {
  // Manche Scanner geben '-' als 'ß' aus (Tastaturlayout).
  final input = raw.trim().replaceAll('ß', '-');

  var m = _qrUrl.firstMatch(input);
  if (m != null) return _fromQrType(m.group(1)!, int.parse(m.group(2)!));

  m = _code39.firstMatch(input);
  if (m != null) return _fromPrefix(m.group(1)!, int.parse(m.group(2)!));

  m = _devFormat.firstMatch(input);
  if (m != null) return _fromPrefix(m.group(1)!, int.parse(m.group(2)!));

  m = _legacyLocation.firstMatch(input);
  if (m != null) return StorageLocationTarget(int.parse(m.group(1)!));

  m = _legacyEan8.firstMatch(input);
  if (m != null) return PartTarget(int.parse(m.group(1)!));

  return null;
}
