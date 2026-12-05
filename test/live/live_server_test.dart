// Optionaler Test gegen eine echte Part-DB-Instanz. Wird übersprungen, wenn
// die Umgebungsvariablen fehlen:
//   PARTDB_URL=parts.example.com PARTDB_TOKEN=tcp_… flutter test test/live
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/api/dio_factory.dart';
import 'package:partpocket/features/auth/data/auth_repository.dart';
import 'package:partpocket/features/auth/data/oauth_login_service.dart';
import 'package:partpocket/features/auth/data/server_discovery.dart';

import '../helpers/fake_http.dart';

void main() {
  final url = Platform.environment['PARTDB_URL'];
  final token = Platform.environment['PARTDB_TOKEN'];
  final skip = url == null ? 'PARTDB_URL nicht gesetzt' : null;

  late AuthRepository repo;
  late MemorySessionStore store;

  setUp(() {
    store = MemorySessionStore();
    final dio = createDio();
    repo = AuthRepository(
      store: store,
      discovery: ServerDiscoveryService(dio),
      oauth: OAuthLoginService(dio: dio, store: store),
      tokenDioFactory: AuthRepository.defaultTokenDio,
    );
  });

  test('Server-Prüfung', () async {
    final d = await repo.checkServer(url!);
    // ignore: avoid_print
    print('base=${d.baseUrl} oauth=${d.oauthAvailable} '
        'dcr=${d.oauth?.supportsDynamicRegistration} '
        'upgraded=${d.oauth?.upgradedToHttps} public=${d.publicInfo?.version}');
  }, skip: skip);

  test('Login mit API-Token', () async {
    final d = await repo.checkServer(url!);
    final s = await repo.loginWithApiToken(d.baseUrl, token!);
    // ignore: avoid_print
    print('user=${s.profile.userName} version=${s.profile.serverVersion} '
        'title=${s.profile.displayName}');
    expect(s.profile.serverVersion, isNotNull);
  }, skip: skip ?? (token == null ? 'PARTDB_TOKEN nicht gesetzt' : null));
}
