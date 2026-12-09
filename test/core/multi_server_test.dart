import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/api/api_providers.dart';
import 'package:partpocket/core/api/models/partdb_info.dart';
import 'package:partpocket/core/auth/credentials.dart';
import 'package:partpocket/core/auth/session_controller.dart';
import 'package:partpocket/core/auth/session_store.dart';
import 'package:partpocket/core/config/server_profile.dart';

import '../helpers/fake_http.dart';

Session _session(String host) => Session(
  profile: ServerProfile(
    id: 'https://$host',
    baseUrl: Uri.parse('https://$host'),
  ),
  credentials: ApiTokenCredentials('tcp_$host'),
);

void main() {
  late MemorySessionStore store;
  late ProviderContainer c;

  setUp(() async {
    store = MemorySessionStore()
      ..session = _session('a.example')
      ..session = _session('b.example'); // aktiv: b
    c = ProviderContainer(
      overrides: [sessionStoreProvider.overrideWithValue(store)],
    );
    await c.read(sessionControllerProvider.future);
  });
  tearDown(() => c.dispose());

  String? active() =>
      c.read(sessionControllerProvider).value?.session?.profile.host;

  test('Wechseln baut die API für den neuen Server', () async {
    expect(active(), 'b.example');
    expect(c.read(partDbApiProvider)!.baseUrl.host, 'b.example');
    expect(await c.read(profilesProvider.future), hasLength(2));

    await c
        .read(sessionControllerProvider.notifier)
        .switchTo('https://a.example');
    expect(active(), 'a.example');
    expect(c.read(partDbApiProvider)!.baseUrl.host, 'a.example');
  });

  test('Logout wechselt zum verbleibenden Server', () async {
    await c.read(sessionControllerProvider.notifier).logout();
    expect(active(), 'a.example');
    expect(store.sessions.keys, ['https://a.example']);
    await c.read(sessionControllerProvider.notifier).logout();
    expect(active(), isNull);
  });

  test('Anderen Server entfernen lässt die aktive Sitzung unberührt', () async {
    await c
        .read(sessionControllerProvider.notifier)
        .removeProfile('https://a.example');
    expect(active(), 'b.example');
    expect(await c.read(profilesProvider.future), hasLength(1));
  });

  test('Server-hinzufügen-Modus endet mit dem Login', () {
    c.read(addServerModeProvider.notifier).set(true);
    c.read(sessionControllerProvider.notifier).signedIn(_session('c.example'));
    expect(c.read(addServerModeProvider), isFalse);
    expect(active(), 'c.example');
  });

  test(
    'Server-Infos aktualisieren Version und Titel des aktiven Profils',
    () async {
      final ctrl = c.read(sessionControllerProvider.notifier);
      await ctrl.applyServerInfo(
        const PartDbInfo(version: '2.16.0', title: 'Lager'),
      );
      final profile = c.read(sessionControllerProvider).value!.session!.profile;
      expect(profile.serverVersion, '2.16.0');
      expect(profile.displayName, 'Lager');
      // dauerhaft gespeichert, anderes Profil unverändert
      expect(
        store.sessions['https://b.example']!.profile.serverVersion,
        '2.16.0',
      );
      expect(
        store.sessions['https://a.example']!.profile.serverVersion,
        isNull,
      );
      // API-Instanz bleibt bestehen (kein Neuaufbau durch Profiländerung)
      final api = c.read(partDbApiProvider);
      // Versionswechsel liefert die alte Version (für den Hinweis).
      expect(
        await ctrl.applyServerInfo(
          const PartDbInfo(version: '2.17.0', title: 'Lager'),
        ),
        '2.16.0',
      );
      expect(
        await ctrl.applyServerInfo(
          const PartDbInfo(version: '2.17.0', title: 'Lager'),
        ),
        isNull,
      );
      expect(c.read(partDbApiProvider), same(api));
    },
  );

  test('abgewählte Anbieter werden je Server gespeichert', () async {
    final ctrl = c.read(sessionControllerProvider.notifier);
    await ctrl.setDeselectedProviders({'tme'});
    expect(
      c
          .read(sessionControllerProvider)
          .value!
          .session!
          .profile
          .deselectedProviders,
      {'tme'},
    );
    final stored = store.sessions['https://b.example']!.profile;
    expect(stored.deselectedProviders, {'tme'});
    expect(
      store.sessions['https://a.example']!.profile.deselectedProviders,
      isEmpty,
    );
    // übersteht Speichern/Laden als JSON
    final json = stored.toJson();
    expect(json['deselected_providers'], ['tme']);
    expect(ServerProfile.fromJson(json).deselectedProviders, {'tme'});
    // ältere gespeicherte Profile ohne das Feld
    expect(
      ServerProfile.fromJson({
        'id': 'x',
        'base_url': 'https://x.example',
      }).deselectedProviders,
      isEmpty,
    );
  });
}
