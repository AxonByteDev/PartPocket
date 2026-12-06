import 'package:flutter/material.dart';

import '../demo/demo_server.dart';

/// Bild aus dem Netz; Bilder der Demo kommen aus der App selbst.
Widget appImage(
  Uri url, {
  Key? key,
  BoxFit fit = BoxFit.contain,
  required ImageErrorWidgetBuilder errorBuilder,
  ImageLoadingBuilder? loadingBuilder,
}) {
  if (url.host == DemoServer.host) {
    final upload = DemoServer.uploads[url.path];
    if (upload != null) {
      return Image.memory(
        upload,
        key: key,
        fit: fit,
        errorBuilder: errorBuilder,
      );
    }
    return Image.asset(
      'assets/demo/${url.pathSegments.last}',
      key: key,
      fit: fit,
      errorBuilder: errorBuilder,
    );
  }
  return Image.network(
    url.toString(),
    key: key,
    fit: fit,
    errorBuilder: errorBuilder,
    loadingBuilder: loadingBuilder,
  );
}
