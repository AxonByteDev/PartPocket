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

  /// Nimmt dieser Typ eine Datei mit [mimeType] und [extension] an?
  /// Der Filter ist frei konfigurierbar: kommagetrennt MIME-Typen
  /// (`image/jpeg`), Platzhalter (`image/*`) oder Endungen (`.jpg`);
  /// leer = alles erlaubt.
  bool accepts({required String mimeType, required String extension}) {
    final mime = mimeType.toLowerCase();
    final ext = extension.toLowerCase().replaceFirst(RegExp(r'^\.?'), '.');
    final tokens = filetypeFilter
        .toLowerCase()
        .split(RegExp(r'[,;\s]+'))
        .where((t) => t.isNotEmpty)
        .toList();
    if (tokens.isEmpty) return true;
    return tokens.any(
      (t) => switch (t) {
        '*' || '*/*' => true,
        _ when t.endsWith('/*') => mime.startsWith(
          t.substring(0, t.length - 1),
        ),
        _ when t.contains('/') =>
          t == mime || (t == 'image/jpg' && mime == 'image/jpeg'),
        _ =>
          t.replaceFirst(RegExp(r'^\*?\.?'), '.') == ext ||
              ({'.jpg', '.jpeg'}.contains(ext) &&
                  {
                    '.jpg',
                    '.jpeg',
                  }.contains(t.replaceFirst(RegExp(r'^\*?\.?'), '.'))),
      },
    );
  }

  /// Erlaubt der Filter ausschließlich Bilder?
  bool get onlyImages {
    final tokens = filetypeFilter
        .toLowerCase()
        .split(RegExp(r'[,;\s]+'))
        .where((t) => t.isNotEmpty);
    return tokens.isNotEmpty &&
        tokens.every(
          (t) =>
              t.startsWith('image/') ||
              RegExp(
                r'^\*?\.(jpe?g|png|gif|webp|bmp|heic|heif|tiff?|svg)$',
              ).hasMatch(t),
        );
  }
}

/// Wählt den Anhangstyp für ein Foto. Die Typen und ihre Namen legt jeder
/// Server-Betreiber selbst fest. Pflicht ist nur, dass der Dateityp-Filter
/// das Foto annimmt; der Name ("Bild", "Foto", "Image" …) und ein reiner
/// Bild-Filter entscheiden nur über die Reihenfolge.
AttachmentTypeRef? pickPhotoAttachmentType(
  List<AttachmentTypeRef> types, {
  String mimeType = 'image/jpeg',
  String extension = '.jpg',
}) {
  final ok = types
      .where((t) => t.accepts(mimeType: mimeType, extension: extension))
      .toList();
  final byName = RegExp(
    r'bild|foto|photo|image|picture|pic|img|abbildung',
    caseSensitive: false,
  );
  return ok.where((t) => byName.hasMatch(t.name) && t.onlyImages).firstOrNull ??
      ok.where((t) => byName.hasMatch(t.name)).firstOrNull ??
      ok.where((t) => t.onlyImages).firstOrNull ??
      ok.firstOrNull;
}
