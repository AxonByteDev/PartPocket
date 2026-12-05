import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../../l10n/app_localizations.dart';
import '../data/part_creation_repository.dart';

/// Fragt nach Kamera oder Fotomediathek und liefert ein verkleinertes Foto.
Future<PhotoData?> pickPhoto(BuildContext context) async {
  final l = AppLocalizations.of(context);
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera_outlined),
            title: Text(l.photoCamera),
            onTap: () => Navigator.pop(context, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: Text(l.photoGallery),
            onTap: () => Navigator.pop(context, ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
  if (source == null) return null;
  try {
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 85,
    );
    if (file == null) return null;
    final name = file.name.isEmpty ? 'foto.jpg' : file.name;
    final lower = name.toLowerCase();
    return PhotoData(
      bytes: await file.readAsBytes(),
      filename: name,
      mimeType: lower.endsWith('.png')
          ? 'image/png'
          : lower.endsWith('.heic')
          ? 'image/heic'
          : 'image/jpeg',
    );
  } on Object {
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l.photoUnavailable)));
    }
    return null;
  }
}
