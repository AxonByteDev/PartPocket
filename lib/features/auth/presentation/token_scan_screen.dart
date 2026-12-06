import 'package:flutter/material.dart';
import 'package:flutter_zxing/scanner.dart' as zx;
import 'package:go_router/go_router.dart';

import '../../../core/ui/code_scanner.dart';
import '../../../l10n/app_localizations.dart';
import '../data/auth_repository.dart';

/// Scannt einen QR-Code mit API-Token und gibt ihn per `pop` zurück.
class TokenScanScreen extends StatefulWidget {
  const TokenScanScreen({super.key});

  @override
  State<TokenScanScreen> createState() => _TokenScanScreenState();
}

class _TokenScanScreenState extends State<TokenScanScreen> {
  final _scanner = CodeScannerController(
    formats: const {zx.BarcodeFormat.qrCode},
  );
  bool _done = false;

  @override
  void dispose() {
    _scanner.dispose();
    super.dispose();
  }

  void _onDetect(String code) {
    if (_done) return;
    final token = extractApiToken(code);
    if (token != null) {
      _done = true;
      context.pop(token);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.scanTokenTitle)),
      body: Stack(
        fit: StackFit.expand,
        children: [
          CodeScannerView(
            controller: _scanner,
            onCode: _onDetect,
            unavailableText: l.cameraUnavailable,
          ),
          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              width: double.infinity,
              color: Colors.black54,
              padding: const EdgeInsets.all(16),
              child: SafeArea(
                top: false,
                child: Text(
                  l.scanTokenHint,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
