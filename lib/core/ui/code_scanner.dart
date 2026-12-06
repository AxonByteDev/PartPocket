import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_zxing/scanner.dart' as zx;

/// Formate auf Part-DB-Etiketten und Lieferanten-Tüten.
const labelFormats = {
  zx.BarcodeFormat.qrCode,
  zx.BarcodeFormat.dataMatrix,
  zx.BarcodeFormat.code39,
  zx.BarcodeFormat.code93,
  zx.BarcodeFormat.code128,
  zx.BarcodeFormat.ean8,
  zx.BarcodeFormat.ean13,
};

/// Kamera-Scanner (zxing-cpp): dekodiert vollständig auf dem Gerät, ohne
/// Google-Dienste, ohne Netzwerk und ohne Telemetrie.
class CodeScannerController {
  CodeScannerController({Set<zx.BarcodeFormat> formats = labelFormats})
    : _inner = zx.ScannerController(formats: formats);

  final zx.ScannerController _inner;

  Future<void> toggleTorch() => _inner.toggleTorch();
  void dispose() => _inner.dispose();
}

/// `false` zeigt statt der Kamera eine schwarze Fläche (Widget-Tests).
final cameraScannerEnabledProvider = Provider<bool>((_) => true);

class CodeScannerView extends ConsumerWidget {
  const CodeScannerView({
    super.key,
    required this.controller,
    required this.onCode,
    required this.unavailableText,
  });

  final CodeScannerController controller;
  final ValueChanged<String> onCode;
  final String unavailableText;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(cameraScannerEnabledProvider)) {
      return const ColoredBox(color: Colors.black);
    }
    return zx.BarcodeScanner(
      controller: controller._inner,
      onDetect: (capture) {
        final code = capture.barcodes
            .map((b) => b.text)
            .where((t) => t.trim().isNotEmpty)
            .firstOrNull;
        if (code != null) onCode(code);
      },
      errorBuilder: (context, _) => ColoredBox(
        color: Colors.black,
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              unavailableText,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ),
      ),
    );
  }
}
