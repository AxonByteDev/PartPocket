import 'package:dio/dio.dart';

import 'api_failure.dart';
import 'error_mapper.dart';
import 'models/partdb_info.dart';

/// Fassade für alle authentifizierten Part-DB-API-Aufrufe.
///
/// Die Part-DB-API ist Beta: Endpunkte, Pfade und Feldnamen werden NUR hier
/// (und in `models/`) verwendet. Features sprechen ausschließlich diese
/// Klasse bzw. Repositories darauf an.
class PartDbApi {
  PartDbApi(this._dio);

  final Dio _dio;

  /// `GET /api/info` – Version und Titel der Instanz.
  Future<PartDbInfo> getInfo() =>
      _getJson('api/info').then(PartDbInfo.fromJson);

  /// `GET /api/tokens/current` – nur bei Anmeldung mit API-Token sinnvoll;
  /// mit OAuth-Tokens liefert Part-DB hier nichts.
  Future<ApiTokenInfo> getCurrentApiToken() =>
      _getJson('api/tokens/current').then(ApiTokenInfo.fromJson);

  Future<Map<String, dynamic>> _getJson(String path,
      {Map<String, dynamic>? query}) async {
    try {
      final res =
          await _dio.get<Map<String, dynamic>>(path, queryParameters: query);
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
}
