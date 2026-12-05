import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../util/safe_url.dart';
import 'api_cache.dart';
import 'api_failure.dart';
import 'error_mapper.dart';
import 'models/attachment_type.dart';
import 'models/label.dart';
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

  /// Legt ein Bauteil an (`POST /api/parts`). Kategorie ist Pflicht.
  Future<Part> createPart({
    required String name,
    required int categoryId,
    String description = '',
    String manufacturerProductNumber = '',
    double? minAmount,
    String? comment,
  }) => _write(
    'POST',
    'api/parts',
    {
      'name': name,
      'category': categoryIri(categoryId),
      if (description.isNotEmpty) 'description': description,
      if (manufacturerProductNumber.isNotEmpty)
        'manufacturer_product_number': manufacturerProductNumber,
      if (minAmount != null && minAmount > 0) 'minamount': minAmount,
    },
    comment: comment,
    parse: Part.fromJson,
  );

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

  // ---------------------------------------------------------- Etiketten

  /// Etikettenprofile; mit [supporting] nur die für diesen Typ.
  Future<List<LabelProfileRef>> getLabelProfiles({
    LabelElementType? supporting,
  }) async {
    try {
      final res = await _dio.get<Map<String, dynamic>>(
        'api/label_profiles',
        queryParameters: {
          if (supporting != null)
            'options.supported_element': supporting.apiValue,
        },
        options: Options(headers: {'Accept': 'application/ld+json'}),
      );
      final members = res.data?['hydra:member'];
      if (members is! List) throw const UnknownFailure('expected a list');
      return members
          .map(LabelProfileRef.fromJsonLd)
          .whereType<LabelProfileRef>()
          .toList();
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

  /// Erzeugt Etiketten als PDF (`POST /api/labels/generate`).
  /// Hinweis: Mit `Accept: application/pdf` antwortet Part-DB 2.15 mit 406,
  /// mit `application/json` kommt das PDF.
  Future<Uint8List> generateLabelPdf({
    required int profileId,
    required LabelElementType type,
    required List<int> ids,
  }) async {
    try {
      final res = await _dio.post<List<int>>(
        'api/labels/generate',
        data: {
          'profileId': profileId,
          'elementIds': ids.join(','),
          'elementType': type.apiValue,
        },
        options: Options(
          responseType: ResponseType.bytes,
          contentType: 'application/json',
          headers: {'Accept': 'application/json'},
        ),
      );
      final bytes = res.data;
      final pdf = bytes == null ? null : Uint8List.fromList(bytes);
      if (pdf == null ||
          pdf.length < 5 ||
          utf8.decode(pdf.sublist(0, 5), allowMalformed: true) != '%PDF-') {
        throw const UnknownFailure('no PDF returned');
      }
      return pdf;
    } on DioException catch (e) {
      throw mapDioException(e);
    }
  }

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

  static String partIri(int id) => '/api/parts/$id';
  static String storageLocationIri(int id) => '/api/storage_locations/$id';
  static String categoryIri(int id) => '/api/categories/$id';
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
        'properties[]': ['id', 'name', 'full_path'],
      });
      result.addAll(items.map(EntityRef.fromJson).whereType<EntityRef>());
      if (items.length < pageSize) break;
    }
    result.sort(
      (a, b) => a.fullPath.toLowerCase().compareTo(b.fullPath.toLowerCase()),
    );
    return result;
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
