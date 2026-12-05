import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/api/api_cache.dart';
import 'package:partpocket/core/api/api_failure.dart';
import 'package:partpocket/core/api/dio_factory.dart';
import 'package:partpocket/core/api/partdb_api.dart';

import '../helpers/fake_http.dart';
import '../helpers/fixtures.dart';

void main() {
  final base = Uri.parse('https://parts.example.com');

  test('Offline: letzte Antwort aus dem Cache, Status wird gemeldet', () async {
    final http = FakeAdapter();
    final cache = MemoryApiCache()..now = () => DateTime.utc(2026, 12, 1, 8);
    final events = <DateTime?>[];
    final api = PartDbApi(
      createDio(baseUrl: base, adapter: http),
      cache: cache,
      onOfflineChanged: events.add,
    );
    http.onJson('GET', '/api/parts/226', 200, fixture('part_226.json'));
    expect((await api.getPart(226)).id, 226);
    expect(events, [null]);

    http.fail('GET', '/api/parts/226', const SocketException('offline'));
    final cached = await api.getPart(226);
    expect(cached.name, contains('ESP8266'));
    expect(events.last, DateTime.utc(2026, 12, 1, 8));

    // Nicht gespeicherte Anfrage → Fehler wie bisher
    http.fail('GET', '/api/parts/1', const SocketException('offline'));
    await expectLater(api.getPart(1), throwsA(isA<ServerUnreachableFailure>()));
  });

  test('Serverfehler (kein Netzproblem) nutzt den Cache nicht', () async {
    final http = FakeAdapter();
    final cache = MemoryApiCache();
    final api = PartDbApi(
      createDio(baseUrl: base, adapter: http),
      cache: cache,
    );
    http.onJson('GET', '/api/parts/226', 200, fixture('part_226.json'));
    await api.getPart(226);
    http.onJson('GET', '/api/parts/226', 404, {'detail': 'Not Found'});
    await expectLater(api.getPart(226), throwsA(isA<NotFoundFailure>()));
  });

  test('Schlüssel unabhängig von der Reihenfolge der Parameter', () {
    expect(cacheKey('api/parts', {'b': 2, 'a': 1}), 'api/parts?a=1&b=2');
    expect(cacheKey('api/parts', {'a': 1, 'b': 2}), 'api/parts?a=1&b=2');
  });

  test('Datei-Cache: schreiben, lesen, leeren', () async {
    final dir = await Directory.systemTemp.createTemp('pp_cache');
    addTearDown(
      () => dir.exists().then((e) => e ? dir.delete(recursive: true) : null),
    );
    final cache = FileApiCache(() async => Directory('${dir.path}/x'));
    await cache.write('api/parts?a=1', [
      {'id': 1},
    ]);
    final hit = await cache.read('api/parts?a=1');
    expect(hit!.data, [
      {'id': 1},
    ]);
    await cache.clear();
    expect(await cache.read('api/parts?a=1'), isNull);
  });
}
