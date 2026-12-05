import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';

/// Herkunft für das Teilen-Menü (auf dem iPad Pflicht).
Rect? _origin(BuildContext context) {
  final box = context.findRenderObject();
  if (box is! RenderBox || !box.hasSize) return null;
  return box.localToGlobal(Offset.zero) & box.size;
}

Future<void> shareText(BuildContext context, String text, {String? subject}) =>
    SharePlus.instance.share(
      ShareParams(
        text: text,
        subject: subject,
        sharePositionOrigin: _origin(context),
      ),
    );

Future<void> shareFile(
  BuildContext context,
  XFile file, {
  String? subject,
  String? fileName,
}) => SharePlus.instance.share(
  ShareParams(
    files: [file],
    fileNameOverrides: fileName == null ? null : [fileName],
    subject: subject,
    sharePositionOrigin: _origin(context),
  ),
);
