import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import '../api/api_providers.dart';
import '../api/models/part.dart';

/// Bild bildschirmfüllend anzeigen, mit Zoomen und Verschieben.
Future<void> showImageViewer(BuildContext context, Uri url, {String? title}) =>
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => ImageViewerScreen(url: url, title: title),
      ),
    );

class ImageViewerScreen extends StatelessWidget {
  const ImageViewerScreen({super.key, required this.url, this.title});

  final Uri url;
  final String? title;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: title == null
            ? null
            : Text(title!, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
      body: InteractiveViewer(
        minScale: 1,
        maxScale: 6,
        child: Center(
          child: Image.network(
            url.toString(),
            key: const Key('imageViewer.image'),
            fit: BoxFit.contain,
            loadingBuilder: (context, child, progress) => progress == null
                ? child
                : const Center(child: CircularProgressIndicator()),
            errorBuilder: (_, _, _) => Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                l.imageLoadFailed,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Vorschaubild eines Anhangs mit Platzhalter. Mit [enlargeOnTap] öffnet
/// ein Tippen das Bild groß (Originaldatei).
class AttachmentThumbnail extends ConsumerWidget {
  const AttachmentThumbnail({
    super.key,
    required this.attachment,
    this.size = 48,
    this.icon = Icons.image_outlined,
    this.useFullImage = false,
    this.enlargeOnTap = false,
    this.title,
  });

  final Attachment? attachment;
  final double size;
  final IconData icon;
  final bool useFullImage;
  final bool enlargeOnTap;

  /// Titel in der Großansicht.
  final String? title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final api = ref.watch(partDbApiProvider);
    final a = attachment;
    final scheme = Theme.of(context).colorScheme;
    final url = api?.resolveMediaUrl(
      useFullImage
          ? (a?.mediaUrl ?? a?.thumbnailUrl)
          : (a?.thumbnailUrl ?? a?.mediaUrl),
    );
    final placeholder = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: scheme.onSurfaceVariant, size: size * 0.5),
    );
    if (url == null) return placeholder;

    final image = ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        color: Colors.white, // Produktfotos haben meist weißen Hintergrund
        width: size,
        height: size,
        child: Image.network(
          url.toString(),
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => placeholder,
          loadingBuilder: (context, child, progress) =>
              progress == null ? child : placeholder,
        ),
      ),
    );
    if (!enlargeOnTap) return image;

    final full = api?.resolveMediaUrl(a?.mediaUrl ?? a?.thumbnailUrl) ?? url;
    return Semantics(
      button: true,
      label: AppLocalizations.of(context).imageEnlarge,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => showImageViewer(context, full, title: title),
        child: image,
      ),
    );
  }
}
