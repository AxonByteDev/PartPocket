import 'package:dio/dio.dart';

/// Erzeugt eine dio-Instanz mit den Standardeinstellungen für Part-DB.
///
/// Die API wird als "plain JSON" angesprochen (`Accept: application/json`),
/// siehe https://docs.part-db.de/api/intro.html.
Dio createDio({Uri? baseUrl, HttpClientAdapter? adapter}) {
  final dio = Dio(
    BaseOptions(
      baseUrl: baseUrl == null ? '' : _withTrailingSlash(baseUrl).toString(),
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 30),
      sendTimeout: const Duration(seconds: 30),
      headers: {'Accept': 'application/json'},
      responseType: ResponseType.json,
      // Statuscodes werden zentral in error_mapper.dart interpretiert.
      validateStatus: (s) => s != null && s >= 200 && s < 300,
    ),
  );
  if (adapter != null) dio.httpClientAdapter = adapter;
  return dio;
}

Uri _withTrailingSlash(Uri u) =>
    u.path.endsWith('/') ? u : u.replace(path: '${u.path}/');
