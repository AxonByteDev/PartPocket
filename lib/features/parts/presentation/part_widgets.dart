import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/ui/image_viewer.dart';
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
class PartThumbnail extends StatelessWidget {
  const PartThumbnail({
    super.key,
    required this.part,
    this.size = 48,
    this.useFullImage = false,
    this.enlargeOnTap = false,
  });

  final Part part;
  final double size;

  /// Für die Detailansicht das Originalbild statt des kleinen Thumbnails.
  final bool useFullImage;

  /// Antippen öffnet das Bild groß.
  final bool enlargeOnTap;

  @override
  Widget build(BuildContext context) => AttachmentThumbnail(
    attachment: part.previewPicture,
    size: size,
    icon: Icons.memory,
    useFullImage: useFullImage,
    enlargeOnTap: enlargeOnTap,
    title: part.name,
  );
}
