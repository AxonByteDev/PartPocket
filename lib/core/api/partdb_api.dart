import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../util/safe_url.dart';
import 'api_cache.dart';
import 'api_failure.dart';
import 'error_mapper.dart';
import 'models/attachment_type.dart';
import 'models/info_provider.dart';
import 'models/part.dart';
import 'models/partdb_info.dart';
import 'models/project.dart';
import 'parts_query.dart';

/// Fassade für alle authentifizierten Part-DB-API-Aufrufe.
///
/// Die Part-DB-API ist Beta: Endpunkte, Pfade und Feldnamen werden NUR hier
/// (und in `models/`, `parts_query.dart`) verwendet. Features sprechen
/// ausschließlich diese Klasse bzw. Repositories darauf an.
///
/// Listen werden als "plain JSON" abgefragt: Part-DB liefert dann ein
/// nacktes Array ohne Gesamtanzahl. "Weitere Seiten vorhanden" wird daran
/// erkannt, dass eine Seite voll ist.
class PartDbApi {
  PartDbApi(this._dio, {ApiCache? cache, this.onOfflineChanged})
    : _cache = cache;

  final Dio _dio;
  final ApiCache? _cache;

  /// Wird mit dem Speicherzeitpunkt aufgerufen, wenn statt des Servers
  /// gespeicherte Daten geliefert werden, und mit `null`, sobald der Server
  /// wieder antwortet.
  final void Function(DateTime? cachedAt)? onOfflineChanged;

  Uri get baseUrl => Uri.parse(_dio.options.baseUrl);

  // ---------------------------------------------------------------- Info

  /// `GET /api/info` – Version und Titel der Instanz.
  Future<PartDbInfo> getInfo() =>
      _getJson('api/info').then(PartDbInfo.fromJson);

  /// `GET /api/tokens/current` – nur bei Anmeldung mit API-Token sinnvoll;
  /// mit OAuth-Tokens liefert Part-DB hier nichts.
  Future<ApiTokenInfo> getCurrentApiToken() =>
      _getJson('api/tokens/current').then(ApiTokenInfo.fromJson);

  // --------------------------------------------------------------- Parts

  Future<List<Part>> getParts(
    PartsQuery query, {
    int page = 1,
    int itemsPerPage = 30,
  }) => _getList(
    'api/parts',
    query.toQueryParameters(page: page, itemsPerPage: itemsPerPage),
  ).then((l) => l.map(Part.fromJson).toList());

  /// Vorschaubild je Bauteil-ID (nur `master_picture_attachment`, für
  /// Listen wie die Inventur; ca. 300 Byte je Bauteil).
  Future<Map<int, Attachment>> getPartPictures() async {
    final items = await _getAllPages<(int, Attachment)>(
      'api/parts',
      {
        'properties[]': ['id', 'master_picture_attachment'],
      },
      (json) {
        if (json is! Map) return null;
        final id = json['id'];
        final a = Attachment.fromJson(json['master_picture_attachment']);
        return id is int && a != null ? (id, a) : null;
      },
    );
    return {for (final (id, a) in items) id: a};
  }

  /// Bauteile mit gesetztem Mindestbestand (`minamount > 0`).
  Future<List<Part>> getPartsWithMinimum() => _getAllPages('api/parts', {
    'minamount[gt]': 0,
    'order[name]': 'asc',
  }, (j) => j is Map<String, dynamic> ? Part.fromJson(j) : null);

  /// Bestände, die als "muss nachgefüllt werden" markiert sind.
  Future<List<PartLot>> getLotsNeedingRefill() =>
      _getAllPages('api/part_lots', {'needs_refill': 'true'}, PartLot.fromJson);

  /// `GET /api/parts/{id}` – enthält im Gegensatz zur Liste vollständige
  /// Parameter (inkl. `formatted`).
  Future<Part> getPart(int id) => _getJson('api/parts/$id').then(Part.fromJson);

  /// Löscht ein Bauteil (`DELETE /api/parts/{id}`, Antwort 204). Part-DB
  /// entfernt dabei auch seine Bestände; Lagerorte und Kategorien bleiben.
  Future<void> deletePart(int id) async {
    try {
      await _dio.delete<void>('api/parts/$id');
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  // ----------------------------------------------------------- Part lots

  Future<PartLot> getPartLot(int id) async {
    final lot = PartLot.fromJson(await _getJson('api/part_lots/$id'));
    if (lot == null) throw const UnknownFailure('invalid part lot');
    return lot;
  }

  /// Setzt die Menge eines Bestands (`PATCH /api/part_lots/{id}`, JSON Merge
  /// Patch). Part-DB protokolliert die Änderung; [comment] landet über den
  /// `_comment`-Parameter im Änderungsprotokoll.
  Future<PartLot> updatePartLotAmount(
    int id,
    double amount, {
    String? comment,
  }) async {
    try {
      final res = await _dio.patch<Map<String, dynamic>>(
        'api/part_lots/$id',
        queryParameters: {
          if (comment != null && comment.trim().isNotEmpty)
            '_comment': comment.trim(),
        },
        data: {'amount': amount},
        options: Options(contentType: 'application/merge-patch+json'),
      );
      final lot = PartLot.fromJson(res.data);
      if (lot == null) throw const UnknownFailure('invalid part lot');
      return lot;
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  /// Löscht einen Bestand (`DELETE /api/part_lots/{id}`, Antwort 204).
  /// Der Lagerort selbst bleibt erhalten; nur die Zuordnung des Bauteils
  /// zu diesem Lagerort verschwindet.
  Future<void> deletePartLot(int id, {String? comment}) async {
    try {
      await _dio.delete<void>(
        'api/part_lots/$id',
        queryParameters: {
          if (comment != null && comment.trim().isNotEmpty)
            '_comment': comment.trim(),
        },
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  /// Alle Anhangstypen (inkl. erlaubter Dateitypen).
  Future<List<AttachmentTypeRef>> getAttachmentTypes() =>
      _getAllPages('api/attachment_types', {
        'properties[]': ['id', 'name', 'filetype_filter'],
      }, AttachmentTypeRef.fromJson);

  /// Lädt eine Datei als Anhang eines Bauteils hoch (`POST /api/attachments`
  /// mit `upload.data` als Base64-Data-URI, siehe Part-DB-Doku "Uploading
  /// files to attachments"). Mit [becomePreview] wird ein Foto zum
  /// Vorschaubild, falls das Bauteil noch keins hat.
  Future<void> uploadPartAttachment({
    required int partId,
    required int attachmentTypeId,
    required String name,
    required List<int> bytes,
    required String filename,
    required String mimeType,
    bool becomePreview = true,
  }) => _write('POST', 'api/attachments', {
    'name': name,
    'attachment_type': attachmentTypeIri(attachmentTypeId),
    'element': partIri(partId),
    'upload': {
      'data': 'data:$mimeType;base64,${base64Encode(bytes)}',
      'filename': filename,
      'becomePreviewIfEmpty': becomePreview,
    },
  }, parse: (_) {});

  /// Verschiebt einen ganzen Bestand an einen anderen Lagerort.
  /// Beziehungen werden in Part-DB als IRI übergeben.
  Future<PartLot> moveWholePartLot(
    int id,
    int storageLocationId, {
    String? comment,
  }) => _write(
    'PATCH',
    'api/part_lots/$id',
    {'storage_location': storageLocationIri(storageLocationId)},
    comment: comment,
    parse: _parseLot,
  );

  /// Legt einen neuen Bestand an (`POST /api/part_lots`).
  Future<PartLot> createPartLot({
    required int partId,
    int? storageLocationId,
    required double amount,
    String description = '',
    String? comment,
  }) => _write(
    'POST',
    'api/part_lots',
    {
      'part': partIri(partId),
      'storage_location': ?(storageLocationId == null
          ? null
          : storageLocationIri(storageLocationId)),
      'amount': amount,
      if (description.isNotEmpty) 'description': description,
    },
    comment: comment,
    parse: _parseLot,
  );

  /// Legt eine Kategorie an (`POST /api/categories`), optional unterhalb
  /// von [parentId].
  Future<EntityRef> createCategory({required String name, int? parentId}) =>
      _write(
        'POST',
        'api/categories',
        {
          'name': name,
          'parent': ?(parentId == null ? null : categoryIri(parentId)),
        },
        parse: (json) {
          final ref = EntityRef.fromJson(json);
          if (ref == null) throw const UnknownFailure('invalid category');
          return ref;
        },
      );

  /// Ergänzt den vollständigen Pfad („Regal → Fach“) aus den
  /// `parent`-Verweisen, wo der Server kein `full_path` liefert (Part-DB
  /// lässt es bei `properties[]`-Abfragen weg).
  static List<EntityRef> withComputedPaths(List<EntityRef> items) {
    final byId = {for (final e in items) e.id: e};
    final cache = <int, String>{};
    String pathOf(EntityRef e, Set<int> seen) {
      final known = cache[e.id];
      if (known != null) return known;
      final parent = e.parentId == null ? null : byId[e.parentId];
      final path = parent == null || !seen.add(e.id)
          ? e.fullPath
          : '${pathOf(parent, seen)} → ${e.name}';
      return cache[e.id] = path;
    }

    return [
      for (final e in items)
        e.parentId != null && e.fullPath == e.name
            ? EntityRef(
                id: e.id,
                name: e.name,
                fullPath: pathOf(e, {}),
                parentId: e.parentId,
              )
            : e,
    ];
  }

  static String partIri(int id) => '/api/parts/$id';
  static String categoryIri(int id) => '/api/categories/$id';
  static String storageLocationIri(int id) => '/api/storage_locations/$id';
  static String attachmentTypeIri(int id) => '/api/attachment_types/$id';

  static PartLot _parseLot(Map<String, dynamic> json) {
    final lot = PartLot.fromJson(json);
    if (lot == null) throw const UnknownFailure('invalid part lot');
    return lot;
  }

  /// POST (JSON) bzw. PATCH (JSON Merge Patch) mit Änderungskommentar.
  Future<T> _write<T>(
    String method,
    String path,
    Map<String, dynamic> data, {
    String? comment,
    required T Function(Map<String, dynamic>) parse,
  }) async {
    try {
      final res = await _dio.request<Map<String, dynamic>>(
        path,
        queryParameters: {
          if (comment != null && comment.trim().isNotEmpty)
            '_comment': comment.trim(),
        },
        data: data,
        options: Options(
          method: method,
          contentType: method == 'PATCH'
              ? 'application/merge-patch+json'
              : 'application/json',
        ),
      );
      final body = res.data;
      if (body == null) throw const UnknownFailure('empty response');
      return parse(body);
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  /// Alle Bestände (inkl. Bauteil-Referenz und Lagerort) für die Inventur.
  Future<List<PartLot>> getAllPartLots() async {
    const pageSize = 500;
    final result = <PartLot>[];
    for (var page = 1; page < 100; page++) {
      final items = await _getList('api/part_lots', {
        'page': page,
        'itemsPerPage': pageSize,
      });
      result.addAll(items.map(PartLot.fromJson).whereType<PartLot>());
      if (items.length < pageSize) break;
    }
    return result;
  }

  /// Inventur eines Bestands – wie `PartLotWithdrawAddHelper::stocktake()` in
  /// Part-DB: gezählte Menge setzen, "Menge unbekannt" zurücksetzen und das
  /// Zähldatum (`last_stocktake_at`) auf [at] setzen.
  Future<PartLot> stocktakePartLot(
    int id,
    double countedAmount, {
    required DateTime at,
    String? comment,
  }) async {
    try {
      final res = await _dio.patch<Map<String, dynamic>>(
        'api/part_lots/$id',
        queryParameters: {
          if (comment != null && comment.trim().isNotEmpty)
            '_comment': comment.trim(),
        },
        data: {
          'amount': countedAmount,
          'instock_unknown': false,
          'last_stocktake_at': at.toUtc().toIso8601String(),
        },
        options: Options(contentType: 'application/merge-patch+json'),
      );
      final lot = PartLot.fromJson(res.data);
      if (lot == null) throw const UnknownFailure('invalid part lot');
      return lot;
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  /// Bestände mit exakt diesem vom Nutzer vergebenen Barcode.
  Future<List<PartLot>> findPartLotsByUserBarcode(String code) => _getList(
    'api/part_lots',
    {'user_barcode': code, 'itemsPerPage': 5},
  ).then((l) => l.map(PartLot.fromJson).whereType<PartLot>().toList());

  // ------------------------------------------------------ Info-Provider

  /// `GET /api/info_providers` – aktive Datenquellen (DigiKey, LCSC, …).
  /// Braucht die Berechtigung „Bauteile aus Info-Providern anlegen“.
  Future<List<InfoProvider>> getInfoProviders() =>
      _getListNetwork('api/info_providers', const {}).then(
        (l) => l.map(InfoProvider.fromJson).whereType<InfoProvider>().toList(),
      );

  /// `POST /api/info_providers/search` – der Server fragt die Anbieter nach
  /// [keyword] (Name, Herstellernummer oder EAN). Ohne [providers] nimmt
  /// Part-DB die in den Systemeinstellungen festgelegten Standard-Anbieter.
  Future<List<ProviderSearchResult>> searchInfoProviders(
    String keyword, {
    List<String>? providers,
  }) async {
    try {
      final res = await _dio.post<dynamic>(
        'api/info_providers/search',
        data: {'keyword': keyword.trim(), 'providers': ?providers},
        options: Options(
          contentType: 'application/json',
          // Anbieter können langsam sein.
          receiveTimeout: const Duration(seconds: 90),
        ),
      );
      final data = res.data;
      final items = data is List ? data : (data is Map ? [data] : const []);
      return items
          .map(ProviderSearchResult.fromJson)
          .whereType<ProviderSearchResult>()
          .toList();
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  /// `POST /api/info_providers/create_part` (ab Part-DB 2.21.0): legt ein
  /// Bauteil mit allen Daten des Anbieters an (Name, Beschreibung, Hersteller,
  /// Parameter, Datenblätter, Bilder, Einkaufsinfos). Liefert die neue ID.
  Future<int> createPartFromInfoProvider({
    required String providerKey,
    required String providerId,
    required int categoryId,
  }) async {
    try {
      final res = await _dio.post<Map<String, dynamic>>(
        'api/info_providers/create_part',
        data: {
          'provider_key': providerKey,
          'provider_id': providerId,
          'category_id': categoryId,
        },
        options: Options(
          contentType: 'application/json',
          receiveTimeout: const Duration(seconds: 120),
        ),
      );
      final id = res.data?['part_id'];
      if (id is! int) throw const UnknownFailure('no part_id in response');
      return id;
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  // ------------------------------------------------------------ Projekte

  /// `GET /api/projects` – alle Projekte, nach Name sortiert.
  Future<List<Project>> getAllProjects() =>
      _getAllPages('api/projects', {'order[name]': 'asc'}, Project.fromJson);

  Future<Project> getProject(int id) async {
    final p = Project.fromJson(await _getJson('api/projects/$id'));
    if (p == null) throw const UnknownFailure('invalid project');
    return p;
  }

  /// `GET /api/projects/{id}/bom` – Stückliste. Das Bauteil ist darin nur
  /// als Referenz (Name, ID) enthalten.
  Future<List<BomEntry>> getProjectBom(int projectId) =>
      _getAllPages('api/projects/$projectId/bom', const {}, BomEntry.fromJson);

  // ----------------------------------------------------- Struktur-Daten

  Future<List<EntityRef>> getAllCategories() => _getAllRefs('api/categories');

  Future<List<EntityRef>> getAllStorageLocations() =>
      _getAllRefs('api/storage_locations');

  Future<EntityRef> getStorageLocation(int id) async {
    final ref = EntityRef.fromJson(await _getJson('api/storage_locations/$id'));
    if (ref == null) throw const UnknownFailure('invalid storage location');
    return ref;
  }

  // ------------------------------------------------------------- Medien

  /// Löst `media_url`/`thumbnail_url` auf: absolut, protokoll-relativ
  /// (`//host/…`) oder server-relativ (`/media/…`).
  Uri? resolveMediaUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    // Protokoll-relativ (`//host/…`) oder server-relativ (`/media/…`) wird
    // gegen die Server-Adresse (https) aufgelöst; nur Web-Adressen zulassen.
    return safeWebUri(uri.hasScheme ? uri : baseUrl.resolveUri(uri));
  }

  /// Lädt ein Dokument (z. B. Datenblatt) zum Anzeigen in der App.
  /// Dateien des eigenen Servers laufen über die angemeldete Verbindung,
  /// fremde Adressen ohne Anmeldedaten. Höchstens [maxBytes].
  Future<Uint8List> downloadDocument(
    Uri url, {
    int maxBytes = 60 * 1024 * 1024,
  }) async {
    final safe = safeWebUri(url);
    if (safe == null) throw const UnknownFailure('unsupported url');
    final client = safe.host == baseUrl.host
        ? _dio
        : (_plain ??= Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 15),
              receiveTimeout: const Duration(seconds: 60),
            ),
          )..httpClientAdapter = _dio.httpClientAdapter);
    final cancel = CancelToken();
    var tooLarge = false;
    try {
      final res = await client.getUri<List<int>>(
        safe,
        cancelToken: cancel,
        options: Options(
          responseType: ResponseType.bytes,
          headers: {'Accept': 'application/pdf, */*'},
        ),
        onReceiveProgress: (received, _) {
          if (received > maxBytes && !tooLarge) {
            tooLarge = true;
            cancel.cancel();
          }
        },
      );
      final data = res.data ?? const <int>[];
      if (data.length > maxBytes) throw const DocumentTooLargeException();
      return data is Uint8List ? data : Uint8List.fromList(data);
    } on DioException catch (e) {
      if (tooLarge) throw const DocumentTooLargeException();
      throw mapDioException(e);
    }
  }

  Dio? _plain;

  /// Seite des Bauteils in der Part-DB-Weboberfläche (leitet auf die
  /// Sprachversion weiter).
  Uri webUrlForPart(int id) => baseUrl.resolve('part/$id');

  // ------------------------------------------------------------ Helfer

  Future<List<T>> _getAllPages<T>(
    String path,
    Map<String, dynamic> query,
    T? Function(Object?) parse,
  ) async {
    const pageSize = 200;
    final result = <T>[];
    for (var page = 1; page < 50; page++) {
      final items = await _getList(path, {
        ...query,
        'page': page,
        'itemsPerPage': pageSize,
      });
      result.addAll(items.map(parse).whereType<T>());
      if (items.length < pageSize) break;
    }
    return result;
  }

  Future<List<EntityRef>> _getAllRefs(String path) async {
    const pageSize = 500;
    final result = <EntityRef>[];
    for (var page = 1; page < 50; page++) {
      final items = await _getList(path, {
        'page': page,
        'itemsPerPage': pageSize,
        'properties[]': ['id', 'name', 'full_path', 'parent'],
      });
      result.addAll(items.map(EntityRef.fromJson).whereType<EntityRef>());
      if (items.length < pageSize) break;
    }
    final withPaths = withComputedPaths(result);
    withPaths.sort(
      (a, b) => a.fullPath.toLowerCase().compareTo(b.fullPath.toLowerCase()),
    );
    return withPaths;
  }

  Future<List<Map<String, dynamic>>> _getListNetwork(
    String path,
    Map<String, dynamic> query,
  ) async {
    try {
      final res = await _dio.get<dynamic>(path, queryParameters: query);
      final data = res.data;
      if (data is! List) throw const UnknownFailure('expected a list');
      return data
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  Future<Map<String, dynamic>> _getJsonNetwork(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        path,
        queryParameters: query,
      );
      final data = res.data;
      if (data == null) throw const UnknownFailure('empty response');
      return data;
    } on DioException catch (e) {
      throw mapDioException(e);
    } on TypeError catch (e) {
      // z. B. HTML statt JSON
      throw UnknownFailure('unexpected response: $e');
    }
  }

  // ------------------------------------------------------ Offline-Cache

  Future<Map<String, dynamic>> _getJson(
    String path, {
    Map<String, dynamic>? query,
  }) async {
    final data = await _cached(
      path,
      query,
      () => _getJsonNetwork(path, query: query),
    );
    if (data is Map) return data.cast<String, dynamic>();
    throw const UnknownFailure('unexpected cached data');
  }

  Future<List<Map<String, dynamic>>> _getList(
    String path,
    Map<String, dynamic> query,
  ) async {
    final data = await _cached(path, query, () => _getListNetwork(path, query));
    if (data is List) {
      return data
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList();
    }
    throw const UnknownFailure('unexpected cached data');
  }

  /// Netzwerk zuerst; nur wenn der Server nicht erreichbar ist, die
  /// zuletzt gespeicherte Antwort.
  Future<Object> _cached(
    String path,
    Map<String, dynamic>? query,
    Future<Object> Function() network,
  ) async {
    final cache = _cache;
    if (cache == null) return network();
    final key = cacheKey(path, query);
    try {
      final data = await network();
      onOfflineChanged?.call(null);
      await cache.write(key, data);
      return data;
    } on ServerUnreachableFailure {
      final hit = await cache.read(key);
      if (hit == null) rethrow;
      onOfflineChanged?.call(hit.savedAt);
      return hit.data;
    }
  }
}

/// Das Dokument ist zu groß, um es in der App anzuzeigen.
class DocumentTooLargeException implements Exception {
  const DocumentTooLargeException();
}
