// Optionaler Test gegen eine echte Part-DB-Instanz. Wird übersprungen, wenn
// die Umgebungsvariablen fehlen:
//   PARTDB_URL=parts.example.com PARTDB_TOKEN=tcp_… flutter test test/live
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:partpocket/core/api/models/attachment_type.dart';
import 'package:partpocket/core/api/models/label.dart';
import 'package:partpocket/features/projects/data/projects_repository.dart';
import 'package:partpocket/features/shopping/data/shopping_repository.dart';
import 'package:partpocket/core/api/dio_factory.dart';
import 'package:partpocket/core/api/partdb_api.dart';
import 'package:partpocket/features/parts/data/parts_repository.dart';
import 'package:partpocket/features/scanner/data/barcode_resolver.dart';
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
    print(
      'base=${d.baseUrl} oauth=${d.oauthAvailable} '
      'dcr=${d.oauth?.supportsDynamicRegistration} '
      'upgraded=${d.oauth?.upgradedToHttps} public=${d.publicInfo?.version}',
    );
  }, skip: skip);

  test(
    'Login mit API-Token',
    () async {
      final d = await repo.checkServer(url!);
      final s = await repo.loginWithApiToken(d.baseUrl, token!);
      // ignore: avoid_print
      print(
        'user=${s.profile.userName} version=${s.profile.serverVersion} '
        'title=${s.profile.displayName}',
      );
      expect(s.profile.serverVersion, isNotNull);
    },
    skip: skip ?? (token == null ? 'PARTDB_TOKEN nicht gesetzt' : null),
  );

  group('Bauteile (nur lesend)', () {
    late PartsRepository parts;
    late PartDbApi api;
    setUp(() async {
      final d = await repo.checkServer(url!);
      api = PartDbApi(AuthRepository.defaultTokenDio(d.baseUrl, token!));
      parts = PartsRepository(api);
    });

    test(
      'Suche, Filter, Detail, Struktur-Daten, Scan',
      () async {
        const f = PartSearchFilter(text: 'esp');
        final batch = await parts.search(f, parts.initialCursor(f));
        // ignore: avoid_print
        print(
          'Suche "esp": ${batch.items.length} Treffer, z. B. ${batch.items.take(3).map((p) => p.name).toList()}',
        );
        expect(batch.items, isNotEmpty);

        final cats = await api.getAllCategories();
        final locs = await api.getAllStorageLocations();
        // ignore: avoid_print
        print(
          'Kategorien: ${cats.length}, Lagerorte: ${locs.length}, z. B. ${locs.first.fullPath}',
        );
        expect(cats, isNotEmpty);

        final locFilter = PartSearchFilter(storageLocation: locs.first);
        final withLoc = await parts.search(
          locFilter,
          parts.initialCursor(locFilter),
        );
        // ignore: avoid_print
        print(
          'Im Lagerort ${locs.first.name} (inkl. Unterorte): ${withLoc.items.length} (1. Seite)',
        );

        final detail = await parts.getPart(batch.items.first.id);
        // ignore: avoid_print
        print(
          'Detail ${detail.name}: ${detail.lots.length} Bestände, ${detail.parameters.length} Parameter, '
          'Bild=${api.resolveMediaUrl(detail.previewPicture?.thumbnailUrl ?? detail.previewPicture?.mediaUrl)}',
        );

        if (detail.lots.isNotEmpty) {
          final dest = await BarcodeResolver(
            api,
          ).resolve('L${detail.lots.first.id.toString().padLeft(4, '0')}');
          expect(
            dest,
            isA<OpenPart>().having((d) => d.partId, 'part', detail.id),
          );
        }
      },
      skip: skip ?? (token == null ? 'PARTDB_TOKEN nicht gesetzt' : null),
    );
    test(
      'Projekte, Inventur, Einkaufsliste, Anhangstypen, Etiketten',
      () async {
        final projects = await ProjectsRepository(api).projects();
        expect(projects, isNotEmpty);
        final (project, lines) = await ProjectsRepository(
          api,
        ).loadBuild(projects.last.id);
        // ignore: avoid_print
        print('Projekt ${project.name}: ${lines.length} Positionen');

        final lots = await api.getAllPartLots();
        expect(lots.every((l) => l.part != null), isTrue);

        final shopping = await ShoppingRepository(api).load();
        // ignore: avoid_print
        print('Einkaufsliste: ${shopping.length} Einträge');

        final types = await api.getAttachmentTypes();
        // ignore: avoid_print
        print('Foto-Anhangstyp: ${pickPhotoAttachmentType(types)?.name}');

        final profiles = await api.getLabelProfiles();
        if (profiles.isNotEmpty) {
          final pdf = await api.generateLabelPdf(
            profileId: profiles.first.id,
            type: LabelElementType.part,
            ids: [lots.first.part!.id],
          );
          expect(pdf.length, greaterThan(100));
        }
      },
      skip: skip ?? (token == null ? 'PARTDB_TOKEN nicht gesetzt' : null),
    );
  });
}
