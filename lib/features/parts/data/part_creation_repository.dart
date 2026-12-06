import '../../../core/api/api_failure.dart';
import '../../../core/api/models/attachment_type.dart';
import '../../../core/api/models/part.dart';
import '../../../core/api/partdb_api.dart';

/// Foto für den Upload (bereits verkleinert).
class PhotoData {
  const PhotoData({
    required this.bytes,
    required this.filename,
    required this.mimeType,
  });
  final List<int> bytes;
  final String filename;
  final String mimeType;
}

class NewPartDraft {
  const NewPartDraft({
    required this.name,
    required this.category,
    this.description = '',
    this.manufacturerProductNumber = '',
    this.minAmount,
    this.storageLocation,
    this.amount = 0,
    this.photo,
  });

  final String name;
  final EntityRef category;
  final String description;
  final String manufacturerProductNumber;
  final double? minAmount;
  final EntityRef? storageLocation;
  final double amount;
  final PhotoData? photo;
}

/// Ergebnis: Bauteil wurde angelegt; Bestand/Foto können einzeln
/// fehlgeschlagen sein (dann ist der Fehler gesetzt).
class NewPartResult {
  const NewPartResult(this.part, {this.lotError, this.photoError});
  final Part part;
  final Object? lotError;
  final Object? photoError;
}

class NoPhotoAttachmentTypeFailure extends UnknownFailure {
  const NoPhotoAttachmentTypeFailure() : super('no attachment type for images');
}

class PartCreationRepository {
  PartCreationRepository(this._api);
  final PartDbApi _api;

  Future<NewPartResult> createPart(NewPartDraft d, {String? comment}) async {
    final part = await _api.createPart(
      name: d.name.trim(),
      categoryId: d.category.id,
      description: d.description.trim(),
      manufacturerProductNumber: d.manufacturerProductNumber.trim(),
      minAmount: d.minAmount,
      comment: comment,
    );

    Object? lotError;
    if (d.storageLocation != null || d.amount > 0) {
      try {
        await _api.createPartLot(
          partId: part.id,
          storageLocationId: d.storageLocation?.id,
          amount: d.amount,
          comment: comment,
        );
      } on Object catch (e) {
        lotError = e;
      }
    }

    Object? photoError;
    if (d.photo != null) {
      try {
        await uploadPhoto(part.id, d.photo!);
      } on Object catch (e) {
        photoError = e;
      }
    }
    return NewPartResult(part, lotError: lotError, photoError: photoError);
  }

  /// Foto als Bild-Anhang hochladen (wird Vorschaubild, falls noch keins).
  Future<void> uploadPhoto(int partId, PhotoData photo) async {
    final dot = photo.filename.lastIndexOf('.');
    final type = pickPhotoAttachmentType(
      await _api.getAttachmentTypes(),
      mimeType: photo.mimeType,
      extension: dot < 0 ? '.jpg' : photo.filename.substring(dot),
    );
    if (type == null) throw const NoPhotoAttachmentTypeFailure();
    await _api.uploadPartAttachment(
      partId: partId,
      attachmentTypeId: type.id,
      name: photo.filename,
      bytes: photo.bytes,
      filename: photo.filename,
      mimeType: photo.mimeType,
    );
  }

  Future<PartLot> createLot({
    required int partId,
    EntityRef? location,
    required double amount,
    String description = '',
    String? comment,
  }) => _api.createPartLot(
    partId: partId,
    storageLocationId: location?.id,
    amount: amount,
    description: description,
    comment: comment,
  );
}
