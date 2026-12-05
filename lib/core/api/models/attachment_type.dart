/// Anhangstyp (z. B. "Bild", "Datenblatt"); beim Hochladen Pflicht.
class AttachmentTypeRef {
  const AttachmentTypeRef({
    required this.id,
    required this.name,
    this.filetypeFilter = '',
  });

  static AttachmentTypeRef? fromJson(Object? json) {
    if (json is! Map) return null;
    final id = json['id'];
    if (id is! int) return null;
    final name = json['name'];
    final filter = json['filetype_filter'];
    return AttachmentTypeRef(
      id: id,
      name: name is String ? name : '',
      filetypeFilter: filter is String ? filter : '',
    );
  }

  final int id;
  final String name;

  /// Erlaubte Dateitypen, z. B. "image/*" oder "application/pdf,image/*".
  final String filetypeFilter;

  bool get acceptsImages {
    final f = filetypeFilter.toLowerCase();
    return f.isEmpty ||
        f.contains('image/') ||
        RegExp(r'\.(jpe?g|png)').hasMatch(f);
  }
}

/// Wählt den passendsten Anhangstyp für ein Foto: erst nach Name
/// ("Bild", "Foto", "Image" …), dann nur Bilder erlaubend, dann irgendeinen,
/// der Bilder annimmt.
AttachmentTypeRef? pickPhotoAttachmentType(List<AttachmentTypeRef> types) {
  final images = types.where((t) => t.acceptsImages).toList();
  final byName = RegExp(r'bild|foto|photo|image|picture', caseSensitive: false);
  bool onlyImages(AttachmentTypeRef t) => t.filetypeFilter
      .toLowerCase()
      .split(',')
      .every((p) => p.trim().startsWith('image/'));
  return images
          .where((t) => byName.hasMatch(t.name) && onlyImages(t))
          .firstOrNull ??
      images.where((t) => byName.hasMatch(t.name)).firstOrNull ??
      images
          .where((t) => t.filetypeFilter.isNotEmpty && onlyImages(t))
          .firstOrNull ??
      images.firstOrNull;
}
