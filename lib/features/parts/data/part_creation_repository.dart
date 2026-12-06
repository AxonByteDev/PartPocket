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

class NoPhotoAttachmentTypeFailure extends UnknownFailure {
  const NoPhotoAttachmentTypeFailure() : super('no attachment type for images');
}

class PartCreationRepository {
  PartCreationRepository(this._api);
  final PartDbApi _api;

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
