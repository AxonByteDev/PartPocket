import 'dart:convert';

import 'package:dio/dio.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/api/error_mapper.dart';
import '../../../core/api/models/partdb_info.dart';
import 'oauth_metadata.dart';

/// Ergebnis der Verbindungsprüfung.
class ServerDiscovery {
  const ServerDiscovery({
    required this.baseUrl,
    this.oauth,
    this.publicInfo,
    this.oauthError,
  });

  final Uri baseUrl;

  /// `null`, wenn der OAuth2-Server nicht aktiviert ist.
  final OAuthMetadata? oauth;

  /// Nur gesetzt, wenn die Instanz `/api/info` anonym beantwortet.
  final PartDbInfo? publicInfo;

  /// Gesetzt, wenn OAuth aktiv ist, die Metadaten aber unbrauchbar/unsicher
  /// sind. Dann bleibt nur der API-Token-Weg.
  final ApiFailure? oauthError;

  bool get oauthAvailable => oauth != null;
}

/// Prüft ohne Anmeldung, ob unter einer URL eine Part-DB-Instanz läuft und
/// ob deren OAuth2-Server aktiv ist.
///
/// Erkennung (abgeleitet aus https://docs.part-db.de/api/ und am echten
/// Server verifiziert):
/// * `GET /api/info` antwortet mit JSON: 200 (anonymer Zugriff erlaubt) oder
///   401 `{"title":"Unauthorized", …}` (API vorhanden, Login nötig).
/// * `GET /.well-known/oauth-authorization-server` (RFC 8414) existiert nur,
///   wenn `OAUTH_SERVER_ENABLED=1`.
class ServerDiscoveryService {
  ServerDiscoveryService(this._dio);

  /// dio OHNE Auth-Interceptor.
  final Dio _dio;

  Future<ServerDiscovery> discover(Uri baseUrl) async {
    final results = await Future.wait([
      _probeApi(baseUrl),
      _probeOAuth(baseUrl),
    ]);
    final info = results[0] as PartDbInfo?;
    final oauth = results[1] as (OAuthMetadata?, ApiFailure?);
    return ServerDiscovery(
      baseUrl: baseUrl,
      publicInfo: info,
      oauth: oauth.$1,
      oauthError: oauth.$2,
    );
  }

  /// Gibt [PartDbInfo] zurück (anonymer Zugriff) oder `null` (Login nötig).
  /// Wirft [ApiFailure], wenn keine Part-DB-API erreichbar ist.
  Future<PartDbInfo?> _probeApi(Uri base) async {
    final Response<dynamic> res;
    try {
      res = await _dio.getUri<dynamic>(
        _resolve(base, 'api/info'),
        options: Options(
          validateStatus: (_) => true,
          responseType: ResponseType.plain,
          followRedirects: false,
        ),
      );
    } on DioException catch (e) {
      throw mapDioException(e);
    }

    final status = res.statusCode ?? 0;
    final contentType = res.headers.value('content-type') ?? '';
    final isJson = contentType.contains('json');

    if (status == 200 && isJson) {
      final json = _decode(res.data);
      if (json != null && json['version'] is String) {
        return PartDbInfo.fromJson(json);
      }
      throw const NotPartDbFailure('/api/info without version');
    }
    if ((status == 401 || status == 403) && isJson) {
      return null; // API vorhanden, Anmeldung erforderlich.
    }
    if (status == 404) {
      final isPartDb = await _rootLooksLikePartDb(base);
      throw isPartDb
          ? const ApiUnavailableFailure('/api/info 404')
          : const NotPartDbFailure('/api/info 404');
    }
    if (status >= 500) throw ServerErrorFailure(status);
    throw NotPartDbFailure('/api/info HTTP $status ($contentType)');
  }

  Future<(OAuthMetadata?, ApiFailure?)> _probeOAuth(Uri base) async {
    try {
      final res = await _dio.getUri<dynamic>(
        _resolve(base, '.well-known/oauth-authorization-server'),
        options: Options(
          validateStatus: (_) => true,
          responseType: ResponseType.plain,
          followRedirects: false,
        ),
      );
      if (res.statusCode != 200) return (null, null);
      final json = _decode(res.data);
      if (json == null) return (null, null);
      return (OAuthMetadata.parse(json, base), null);
    } on ApiFailure catch (f) {
      return (null, f);
    } on DioException {
      // Netzwerkfehler meldet bereits _probeApi.
      return (null, null);
    }
  }

  Future<bool> _rootLooksLikePartDb(Uri base) async {
    try {
      final res = await _dio.getUri<dynamic>(
        _resolve(base, ''),
        options: Options(
          validateStatus: (_) => true,
          responseType: ResponseType.plain,
          headers: {'Accept': 'text/html'},
        ),
      );
      return res.data.toString().contains('Part-DB');
    } on DioException {
      return false;
    }
  }

  static Uri _resolve(Uri base, String path) {
    final prefix = base.path.endsWith('/') ? base.path : '${base.path}/';
    return base.replace(path: '$prefix$path');
  }

  static Map<String, dynamic>? _decode(dynamic data) {
    if (data is Map<String, dynamic>) return data;
    if (data is String) {
      try {
        final decoded = jsonDecode(data);
        return decoded is Map<String, dynamic> ? decoded : null;
      } on FormatException {
        return null;
      }
    }
    return null;
  }
}
