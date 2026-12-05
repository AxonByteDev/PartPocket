import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/api/models/part.dart';

/// Formatiert eine Menge passend zur Maßeinheit des Bauteils.
String formatAmount(
  BuildContext context,
  double amount,
  MeasurementUnitRef? unit,
) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  final integer = unit == null || unit.isInteger;
  final number = integer
      ? NumberFormat.decimalPattern(locale).format(amount.round())
      : NumberFormat.decimalPatternDigits(
          locale: locale,
          decimalDigits: 3,
        ).format(amount).replaceFirst(RegExp(r'[.,]?0+$'), '');
  final symbol = unit?.unit;
  return symbol == null || symbol.isEmpty ? number : '$number $symbol';
}

/// Vorschaubild eines Bauteils (Hauptbild oder erstes Bild-Attachment).
class PartThumbnail extends ConsumerWidget {
  const PartThumbnail({
    super.key,
    required this.part,
    this.size = 48,
    this.useFullImage = false,
  });

  final Part part;
  final double size;

  /// Für die Detailansicht das Originalbild statt des kleinen Thumbnails.
  final bool useFullImage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final api = ref.watch(partDbApiProvider);
    final picture = part.previewPicture;
    final scheme = Theme.of(context).colorScheme;
    final url = api?.resolveMediaUrl(
      useFullImage
          ? (picture?.mediaUrl ?? picture?.thumbnailUrl)
          : (picture?.thumbnailUrl ?? picture?.mediaUrl),
    );

    final placeholder = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(
        Icons.memory,
        color: scheme.onSurfaceVariant,
        size: size * 0.5,
      ),
    );
    if (url == null) return placeholder;

    return ClipRRect(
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
  }
}
