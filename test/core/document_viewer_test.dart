import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/api/api_providers.dart';
import 'package:partpocket/core/api/dio_factory.dart';
import 'package:partpocket/core/api/partdb_api.dart';
import 'package:partpocket/core/ui/document_viewer.dart';
import 'package:partpocket/l10n/app_localizations.dart';

import '../helpers/fake_http.dart';

void main() {
  final base = Uri.parse('https://parts.example.com');

  (PartDbApi, FakeAdapter) makeApi() {
    final http = FakeAdapter();
    final dio = createDio(baseUrl: base, adapter: http)
      ..options.headers['Authorization'] = 'Bearer tcp_test';
    return (PartDbApi(dio), http);
  }

  test('PDF-Erkennung über die Kennung, nicht über die Endung', () {
    expect(isPdfData(Uint8List.fromList(utf8.encode('%PDF-1.7\n…'))), isTrue);
    expect(
      isPdfData(
        Uint8List.fromList([0xEF, 0xBB, 0xBF, ...utf8.encode('%PDF-')]),
      ),
      isTrue,
    );
    expect(
      isPdfData(Uint8List.fromList(utf8.encode('<!DOCTYPE html><html>'))),
      isFalse,
    );
    expect(isPdfData(Uint8List(0)), isFalse);
  });

  test('Dateiname zum Teilen', () {
    expect(
      documentFileName(Uri.parse('https://x.de/media/ds/NE555%20TI.pdf'), 'x'),
      'NE555 TI.pdf',
    );
    expect(
      documentFileName(Uri.parse('https://x.de/datasheet?id=3'), 'NE555/TI'),
      'NE555_TI.pdf',
    );
  });

  test('eigener Server: mit Anmeldung, fremder Server: ohne', () async {
    final (api, http) = makeApi();
    http.on('GET', '/media/ds.pdf', (_) => FakeResponse(200, '%PDF-1.4 x'));
    http.on('GET', '/ds/ne555.pdf', (_) => FakeResponse(200, '%PDF-1.4 y'));

    final own = await api.downloadDocument(base.resolve('/media/ds.pdf'));
    expect(utf8.decode(own), '%PDF-1.4 x');
    expect(http.requests.last.headers['Authorization'], 'Bearer tcp_test');

    final foreign = await api.downloadDocument(
      Uri.parse('https://www.ti.com/ds/ne555.pdf'),
    );
    expect(utf8.decode(foreign), '%PDF-1.4 y');
    expect(http.requests.last.uri.host, 'www.ti.com');
    expect(http.requests.last.headers.containsKey('Authorization'), isFalse);
  });

  test('zu große Dateien und fremde Schemata werden abgelehnt', () async {
    final (api, http) = makeApi();
    http.on('GET', '/big.pdf', (_) => FakeResponse(200, '%PDF-${'x' * 200}'));
    await expectLater(
      api.downloadDocument(base.resolve('/big.pdf'), maxBytes: 100),
      throwsA(isA<DocumentTooLargeException>()),
    );
    await expectLater(
      api.downloadDocument(Uri.parse('file:///etc/passwd')),
      throwsA(anything),
    );
  });

  test('Webseiten erkennen (Link auf Herstellerseite statt Datei)', () {
    Uint8List b(String s) => Uint8List.fromList(utf8.encode(s));
    expect(isHtmlData(b('\n  <!DOCTYPE html><html>')), isTrue);
    expect(isHtmlData(b('<html lang="de">')), isTrue);
    expect(isHtmlData(b('%PDF-1.4')), isFalse);
    expect(isHtmlData(Uint8List.fromList([0x50, 0x4B, 3, 4])), isFalse);
  });

  test('Dateiname für beliebige Dateien', () {
    expect(
      documentFileName(
        Uri.parse('https://x.de/media/project/4/gerber.zip'),
        'Gerber',
        pdf: false,
      ),
      'gerber.zip',
    );
    expect(
      documentFileName(
        Uri.parse('https://x.de/file?id=9'),
        'Gerber',
        pdf: false,
      ),
      'Gerber',
    );
  });

  testWidgets('andere Datei (z. B. ZIP): teilen/speichern oder Browser', (
    tester,
  ) async {
    final (api, http) = makeApi();
    http.on(
      'GET',
      '/media/project/4/gerber.zip',
      (_) => FakeResponse(200, 'PK\u0003\u0004 zipdaten', 'application/zip'),
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [partDbApiProvider.overrideWithValue(api)],
        child: MaterialApp(
          locale: const Locale('de'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: DocumentViewerScreen(
            url: base.resolve('/media/project/4/gerber.zip'),
            title: 'Gerber',
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Gerber'), findsOneWidget);
    expect(find.byKey(const Key('document.shareFile')), findsOneWidget);
    expect(find.byKey(const Key('document.browser')), findsOneWidget);
    expect(find.textContaining('nicht selbst anzeigen'), findsOneWidget);
  });
}
