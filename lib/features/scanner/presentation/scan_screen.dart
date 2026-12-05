import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/ui/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../../parts/application/parts_providers.dart';
import '../data/barcode_resolver.dart';

final barcodeResolverProvider = Provider<BarcodeResolver>((ref) {
  final api = ref.watch(partDbApiProvider);
  if (api == null) throw StateError('not logged in');
  return BarcodeResolver(api);
});

/// Part-DB-Etiketten scannen und direkt zum Bauteil bzw. Lagerort springen.
/// Mit manueller Eingabe (z. B. im iOS-Simulator ohne Kamera).
class ScanScreen extends ConsumerStatefulWidget {
  const ScanScreen({super.key, this.returnResult = false, this.title});

  /// Statt zu navigieren das Ergebnis ([ScanDestination]) zurückgeben –
  /// z. B. für das Scannen in der Inventur.
  final bool returnResult;
  final String? title;

  static const manualFieldKey = Key('scan.manual');

  @override
  ConsumerState<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends ConsumerState<ScanScreen> {
  final _scanner = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
    formats: const [
      BarcodeFormat.qrCode,
      BarcodeFormat.dataMatrix,
      BarcodeFormat.code39,
      BarcodeFormat.code93,
      BarcodeFormat.code128,
      BarcodeFormat.ean8,
      BarcodeFormat.ean13,
    ],
  );
  final _manual = TextEditingController();
  bool _busy = false;
  String? _lastCode;
  Object? _error;

  @override
  void dispose() {
    _scanner.dispose();
    _manual.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) {
    if (_busy) return;
    final code = capture.barcodes
        .map((b) => b.rawValue)
        .whereType<String>()
        .where((v) => v.trim().isNotEmpty)
        .firstOrNull;
    if (code == null || code == _lastCode) return;
    _resolve(code);
  }

  Future<void> _resolve(String code) async {
    setState(() {
      _busy = true;
      _error = null;
      _lastCode = code;
    });
    try {
      final dest = await ref.read(barcodeResolverProvider).resolve(code);
      if (!mounted) return;
      if (widget.returnResult) {
        Navigator.pop(context, dest);
        return;
      }
      switch (dest) {
        case OpenPart(:final partId, :final highlightLotId):
          await context.push(
            '/parts/$partId${highlightLotId == null ? '' : '?lot=$highlightLotId'}',
          );
        case OpenStorageLocation(:final location):
          ref.read(partSearchProvider.notifier).showStorageLocation(location);
          context.go('/parts');
          return;
      }
      // Zurück vom Bauteil: derselbe Code darf wieder gescannt werden.
      if (mounted) setState(() => _lastCode = null);
    } on Object catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title ?? l.navScan),
        actions: [
          IconButton(
            tooltip: l.torch,
            icon: const Icon(Icons.flashlight_on_outlined),
            onPressed: () => _scanner.toggleTorch(),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                MobileScanner(
                  controller: _scanner,
                  onDetect: _onDetect,
                  errorBuilder: (context, error) => ColoredBox(
                    color: Colors.black,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          l.cameraUnavailable,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white),
                        ),
                      ),
                    ),
                  ),
                ),
                // Zielrahmen
                Center(
                  child: Container(
                    width: 240,
                    height: 240,
                    decoration: BoxDecoration(
                      border: Border.all(color: Colors.white70, width: 2),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                if (_busy)
                  ColoredBox(
                    color: Colors.black45,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const CircularProgressIndicator(),
                          const SizedBox(height: 12),
                          Text(
                            l.resolving,
                            style: const TextStyle(color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (_error != null) ...[
                    if (_error is UnknownBarcodeException)
                      Text(
                        l.unknownBarcode(
                          (_error! as UnknownBarcodeException).code,
                        ),
                        style: TextStyle(color: theme.colorScheme.error),
                      )
                    else
                      ErrorBanner(_error!),
                    const SizedBox(height: 8),
                  ] else ...[
                    Text(l.scanHint, style: theme.textTheme.bodySmall),
                    const SizedBox(height: 8),
                  ],
                  TextField(
                    key: ScanScreen.manualFieldKey,
                    controller: _manual,
                    enabled: !_busy,
                    autocorrect: false,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (v) => v.trim().isEmpty ? null : _resolve(v),
                    decoration: InputDecoration(
                      labelText: l.manualCodeLabel,
                      hintText: l.manualCodeHint,
                      isDense: true,
                      suffixIcon: IconButton(
                        tooltip: l.lookUp,
                        icon: const Icon(Icons.arrow_forward),
                        onPressed: _busy || _manual.text.trim().isEmpty
                            ? null
                            : () => _resolve(_manual.text),
                      ),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Öffnet den Scanner als eigene Seite und liefert das Ziel des Codes.
Future<ScanDestination?> scanForDestination(
  BuildContext context, {
  String? title,
}) => Navigator.of(context, rootNavigator: true).push<ScanDestination>(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => ScanScreen(returnResult: true, title: title),
  ),
);
