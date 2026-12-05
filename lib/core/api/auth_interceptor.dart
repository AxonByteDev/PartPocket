import 'package:dio/dio.dart';

import '../auth/token_manager.dart';
import 'error_mapper.dart';

/// Hängt den Bearer-Token an, erneuert abgelaufene OAuth-Tokens vorab und
/// wiederholt eine Anfrage einmalig nach einer 401-Antwort.
class AuthInterceptor extends Interceptor {
  AuthInterceptor(this._tokens, this._dio);

  final TokenManager _tokens;

  /// Die dio-Instanz, an der der Interceptor hängt (für Wiederholungen).
  final Dio _dio;

  static const _retriedKey = 'partpocket.auth_retried';

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final token = await _tokens.validAccessToken();
      options.headers['Authorization'] = 'Bearer $token';
      handler.next(options);
    } on Object catch (e) {
      handler.reject(DioException(requestOptions: options, error: e));
    }
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final req = err.requestOptions;
    if (err.response?.statusCode != 401 || req.extra[_retriedKey] == true) {
      return handler.next(_withFailure(err));
    }
    final sent =
        (req.headers['Authorization'] as String?)?.replaceFirst(
          'Bearer ',
          '',
        ) ??
        '';
    final newToken = await _tokens.handleUnauthorized(sent);
    if (newToken == null) return handler.next(_withFailure(err));

    try {
      req.extra[_retriedKey] = true;
      final res = await _dio.fetch<dynamic>(req);
      handler.resolve(res);
    } on DioException catch (e) {
      handler.next(_withFailure(e));
    }
  }

  /// Hängt die fachliche [ApiFailure] als `error` an, damit Aufrufer nur
  /// `ApiFailure` behandeln müssen.
  DioException _withFailure(DioException e) =>
      e.copyWith(error: mapDioException(e));
}
