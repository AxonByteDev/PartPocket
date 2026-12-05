import '../../../core/api/models/part.dart';
import '../../../core/api/partdb_api.dart';
import '../../../core/api/parts_query.dart';
import '../domain/barcode_parser.dart';

/// Wohin die App nach einem Scan springt.
sealed class ScanDestination {
  const ScanDestination();
}

class OpenPart extends ScanDestination {
  const OpenPart(this.partId, {this.highlightLotId});
  final int partId;

  /// Gescannter Bestand, der in der Detailansicht hervorgehoben wird.
  final int? highlightLotId;
}

class OpenStorageLocation extends ScanDestination {
  const OpenStorageLocation(this.location);
  final EntityRef location;
}

class UnknownBarcodeException implements Exception {
  const UnknownBarcodeException(this.code);
  final String code;
}

/// Löst einen gescannten Code in ein Ziel auf – in derselben Reihenfolge
/// wie Part-DB selbst: internes Format → Benutzer-Barcode eines Bestands →
/// IPN eines Bauteils.
class BarcodeResolver {
  BarcodeResolver(this._api);
  final PartDbApi _api;

  Future<ScanDestination> resolve(String raw) async {
    final code = raw.trim();
    if (code.isEmpty) throw UnknownBarcodeException(raw);

    final internal = parseInternalBarcode(code);
    if (internal != null) return _resolveTarget(internal);

    final lots = await _api.findPartLotsByUserBarcode(code);
    if (lots.isNotEmpty) return _resolveTarget(PartLotTarget(lots.first.id));

    final parts = await _api.getParts(
      PartsQuery(
        text: code,
        textField: PartTextField.ipn,
        exact: true,
        includeChildren: false,
      ),
      itemsPerPage: 1,
    );
    if (parts.isNotEmpty) return OpenPart(parts.first.id);

    throw UnknownBarcodeException(code);
  }

  Future<ScanDestination> _resolveTarget(ScanTarget target) async {
    switch (target) {
      case PartTarget(:final id):
        return OpenPart(id);
      case PartLotTarget(:final id):
        final lot = await _api.getPartLot(id);
        final part = lot.part;
        if (part == null) throw UnknownBarcodeException('L$id');
        return OpenPart(part.id, highlightLotId: id);
      case StorageLocationTarget(:final id):
        return OpenStorageLocation(await _api.getStorageLocation(id));
    }
  }
}
