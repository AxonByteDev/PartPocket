import 'dart:io';

import 'package:dio/dio.dart';

import 'api_failure.dart';

/// Übersetzt dio-Fehler in [ApiFailure]. Einzige Stelle, an der
/// HTTP-Statuscodes interpretiert werden.
ApiFailure mapDioException(DioException e) {
  if (e.error is ApiFailure) return e.error as ApiFailure;

  switch (e.type) {
    case DioExceptionType.badCertificate:
      return CertificateFailure(e.message);
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.sendTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.transformTimeout:
      return ServerUnreachableFailure(e.message ?? 'timeout');
    case DioExceptionType.connectionError:
    case DioExceptionType.unknown:
      final err = e.error;
      if (err is HandshakeException || err is TlsException) {
        return CertificateFailure(err.toString());
      }
      if (err is SocketException ||
          e.type == DioExceptionType.connectionError) {
        return ServerUnreachableFailure(err?.toString() ?? e.message);
      }
      return UnknownFailure(err?.toString() ?? e.message);
    case DioExceptionType.cancel:
      return const UnknownFailure('cancelled');
    case DioExceptionType.badResponse:
      return mapStatus(e.response?.statusCode ?? 0, _detail(e.response));
  }
}

ApiFailure mapStatus(int status, [String? detail]) {
  if (status == 401) return UnauthorizedFailure(detail);
  if (status == 403) return ForbiddenFailure(detail);
  if (status == 404) return NotFoundFailure(detail);
  if (status >= 500) return ServerErrorFailure(status, detail);
  return UnknownFailure('HTTP $status${detail == null ? '' : ': $detail'}');
}

String? _detail(Response<dynamic>? r) {
  final data = r?.data;
  if (data is Map) {
    final d = data['detail'] ?? data['error_description'] ?? data['title'];
    if (d is String) return d;
  }
  return null;
}
