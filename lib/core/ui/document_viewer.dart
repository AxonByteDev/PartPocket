import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/app_localizations.dart';
import '../api/api_providers.dart';
import '../api/partdb_api.dart';
import '../util/safe_url.dart';
import 'failure_messages.dart';
import 'share.dart';

/// Dokument (Datenblatt) in der App anzeigen statt herunterzuladen.
Future<void> showDocumentViewer(
  BuildContext context,
  Uri url, {
  required String title,
}) => Navigator.of(context, rootNavigator: true).push(
  MaterialPageRoute(
    fullscreenDialog: true,
    builder: (_) => DocumentViewerScreen(url: url, title: title),
  ),
);

/// Beginnt der Inhalt mit der PDF-Kennung?
bool isPdfData(Uint8List data) {
  // Laut Spezifikation darf vor `%PDF-` noch etwas stehen (max. 1 KB).
  final head = data.length > 1024 ? data.sublist(0, 1024) : data;
  for (var i = 0; i + 4 < head.length; i++) {
    if (head[i] == 0x25 && // %
        head[i + 1] == 0x50 && // P
        head[i + 2] == 0x44 && // D
        head[i + 3] == 0x46 && // F
        head[i + 4] == 0x2D) {
      return true;
    }
  }
  return false;
}

/// Sieht der Inhalt wie eine Webseite aus (z. B. Link auf eine
/// Herstellerseite statt auf eine Datei)?
bool isHtmlData(Uint8List data) {
  final head = String.fromCharCodes(
    data.length > 512 ? data.sublist(0, 512) : data,
  ).trimLeft().toLowerCase().replaceFirst('\ufeff', '');
  return head.startsWith('<!doctype html') ||
      head.startsWith('<html') ||
      (head.startsWith('<?xml') && head.contains('<html'));
}

/// Dateiname zum Teilen: aus der Adresse, sonst aus dem Titel.
String documentFileName(Uri url, String title, {bool pdf = true}) {
  final last = url.pathSegments.where((s) => s.isNotEmpty).lastOrNull;
  if (last != null &&
      RegExp(r'\.[a-z0-9]{1,8}$', caseSensitive: false).hasMatch(last)) {
    return Uri.decodeComponent(last);
  }
  final base = title.replaceAll(RegExp(r'[\\/:*?"<>|]+'), '_').trim();
  final name = base.isEmpty ? 'Dokument' : base;
  return pdf && !name.toLowerCase().endsWith('.pdf') ? '$name.pdf' : name;
}

class DocumentViewerScreen extends ConsumerStatefulWidget {
  const DocumentViewerScreen({
    super.key,
    required this.url,
    required this.title,
  });

  final Uri url;
  final String title;

  @override
  ConsumerState<DocumentViewerScreen> createState() =>
      _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends ConsumerState<DocumentViewerScreen> {
  late Future<Uint8List> _future = _load();
  final _pdf = PdfViewerController();
  bool _handedToBrowser = false;

  Future<Uint8List> _load() {
    final api = ref.read(partDbApiProvider);
    if (api == null) return Future.error(StateError('not logged in'));
    return api.downloadDocument(widget.url);
  }

  void _retry() => setState(() => _future = _load());

  Future<void> _openInBrowser() async {
    final url = safeWebUri(widget.url);
    if (url == null) return;
    try {
      await launchUrl(url, mode: LaunchMode.inAppBrowserView);
    } on Object {
      // Kein Browser verfügbar: Viewer bleibt offen.
    }
  }

  void _onLink(PdfLink link) {
    final dest = link.dest;
    if (dest != null) {
      _pdf.goToDest(dest);
      return;
    }
    final url = safeWebUri(link.url);
    if (url != null) launchUrl(url, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return FutureBuilder<Uint8List>(
      future: _future,
      builder: (context, snap) {
        final data = snap.data;
        final pdf = data != null && isPdfData(data);
        // Webseite statt Datei: direkt im Browser öffnen.
        if (data != null && !pdf && isHtmlData(data) && !_handedToBrowser) {
          _handedToBrowser = true;
          WidgetsBinding.instance.addPostFrameCallback((_) async {
            await _openInBrowser();
            if (mounted) Navigator.of(this.context).maybePop();
          });
        }
        return Scaffold(
          appBar: AppBar(
            title: Text(
              widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              if (data != null && (pdf || !isHtmlData(data)))
                Builder(
                  builder: (context) => IconButton(
                    key: const Key('document.share'),
                    tooltip: l.documentShare,
                    icon: const Icon(Icons.ios_share),
                    onPressed: () => shareFile(
                      context,
                      XFile.fromData(
                        data,
                        mimeType: pdf
                            ? 'application/pdf'
                            : 'application/octet-stream',
                      ),
                      fileName: documentFileName(
                        widget.url,
                        widget.title,
                        pdf: pdf,
                      ),
                    ),
                  ),
                ),
              IconButton(
                tooltip: l.documentOpenInBrowser,
                icon: const Icon(Icons.open_in_browser),
                onPressed: _openInBrowser,
              ),
            ],
          ),
          body: switch (snap) {
            AsyncSnapshot(connectionState: ConnectionState.waiting) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 12),
                  Text(l.documentLoading),
                ],
              ),
            ),
            AsyncSnapshot(:final error?) => _Message(
              message: error is DocumentTooLargeException
                  ? Text(l.documentTooLarge, textAlign: TextAlign.center)
                  : ErrorBanner(error),
              actions: [
                if (error is! DocumentTooLargeException)
                  TextButton(onPressed: _retry, child: Text(l.retry)),
                FilledButton.tonal(
                  onPressed: _openInBrowser,
                  child: Text(l.documentOpenInBrowser),
                ),
              ],
            ),
            _ when !pdf => _Message(
              message: Text(
                isHtmlData(data!) ? l.documentLoading : l.documentNotViewable,
                textAlign: TextAlign.center,
              ),
              actions: [
                if (!isHtmlData(data))
                  Builder(
                    builder: (context) => FilledButton.tonal(
                      key: const Key('document.shareFile'),
                      onPressed: () => shareFile(
                        context,
                        XFile.fromData(
                          data,
                          mimeType: 'application/octet-stream',
                        ),
                        fileName: documentFileName(
                          widget.url,
                          widget.title,
                          pdf: false,
                        ),
                      ),
                      child: Text(l.documentShare),
                    ),
                  ),
                OutlinedButton(
                  key: const Key('document.browser'),
                  onPressed: _openInBrowser,
                  child: Text(l.documentOpenInBrowser),
                ),
              ],
            ),
            _ => PdfViewer.data(
              data,
              key: const Key('document.pdf'),
              sourceName: widget.url.toString(),
              controller: _pdf,
              params: PdfViewerParams(
                linkHandlerParams: PdfLinkHandlerParams(onLinkTap: _onLink),
                errorBannerBuilder: (context, error, stack, ref) => _Message(
                  message: Text(
                    l.documentRenderFailed,
                    textAlign: TextAlign.center,
                  ),
                  actions: [
                    FilledButton.tonal(
                      onPressed: _openInBrowser,
                      child: Text(l.documentOpenInBrowser),
                    ),
                  ],
                ),
              ),
            ),
          },
        );
      },
    );
  }
}

class _Message extends StatelessWidget {
  const _Message({required this.message, required this.actions});

  final Widget message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          message,
          const SizedBox(height: 16),
          Wrap(spacing: 8, runSpacing: 8, children: actions),
        ],
      ),
    ),
  );
}
