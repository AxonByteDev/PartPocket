import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'package:partpocket/core/auth/credentials.dart';
import 'package:partpocket/core/auth/session_store.dart';
import 'package:partpocket/core/config/server_profile.dart';

typedef FakeHandler = FutureOr<FakeResponse> Function(RequestOptions req);

class FakeResponse {
  FakeResponse(this.status, [Object? body, String? contentType])
    : body = body is String ? body : (body == null ? '' : jsonEncode(body)),
      contentType =
          contentType ?? (body is String ? 'text/html' : 'application/json');

  final int status;
  final String body;
  final String contentType;
}

/// Minimaler HTTP-Adapter für dio-Tests: Routing über "METHOD path".
class FakeAdapter implements HttpClientAdapter {
  final Map<String, FakeHandler> routes = {};
  final List<RequestOptions> requests = [];

  void on(String method, String path, FakeHandler handler) =>
      routes['$method $path'] = handler;

  void onJson(String method, String path, int status, Object? body) =>
      on(method, path, (_) async => FakeResponse(status, body));

  /// Wirft beim Aufruf von [path] eine Verbindungs-Exception.
  void fail(String method, String path, Object error) => on(
    method,
    path,
    (req) async => throw DioException(
      requestOptions: req,
      error: error,
      type: DioExceptionType.unknown,
    ),
  );

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final key = '${options.method} ${options.uri.path}';
    final handler = routes[key];
    if (handler == null) {
      return ResponseBody.fromString(
        'not found',
        404,
        headers: {
          Headers.contentTypeHeader: ['text/html'],
        },
      );
    }
    final r = await handler(options);
    return ResponseBody.fromString(
      r.body,
      r.status,
      headers: {
        Headers.contentTypeHeader: [r.contentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

/// In-Memory-[SessionStore] für Tests.
class MemorySessionStore implements SessionStore {
  /// Alle gespeicherten Sitzungen (in Einfüge-Reihenfolge).
  final Map<String, Session> sessions = {};
  String? activeId;
  final Map<String, String> clientIds = {};
  int updateCount = 0;

  /// Aktive Sitzung; Setzen speichert sie zusätzlich in [sessions].
  Session? get session => activeId == null ? null : sessions[activeId];
  set session(Session? s) {
    if (s == null) {
      activeId = null;
      return;
    }
    sessions[s.profile.id] = s;
    activeId = s.profile.id;
  }

  @override
  Future<Session?> loadActiveSession() async => session;

  @override
  Future<void> saveSession(Session s) async => session = s;

  @override
  Future<void> updateCredentials(String profileId, Credentials c) async {
    updateCount++;
    final s = sessions[profileId];
    if (s != null) sessions[profileId] = s.copyWith(credentials: c);
  }

  @override
  Future<void> updateProfile(ServerProfile profile) async {
    final s = sessions[profile.id];
    if (s != null) sessions[profile.id] = s.copyWith(profile: profile);
  }

  @override
  Future<void> clearSession() async {
    if (activeId != null) sessions.remove(activeId);
    activeId = null;
  }

  @override
  Future<List<ServerProfile>> loadProfiles() async => [
    for (final s in sessions.values) s.profile,
  ];

  @override
  Future<Session?> activate(String profileId) async {
    if (!sessions.containsKey(profileId)) return null;
    activeId = profileId;
    return sessions[profileId];
  }

  @override
  Future<void> removeProfile(String profileId) async {
    sessions.remove(profileId);
    if (activeId == profileId) activeId = null;
  }

  @override
  Future<String?> loadClientId(Uri baseUrl) async =>
      clientIds[baseUrl.toString()];

  @override
  Future<void> saveClientId(Uri baseUrl, String clientId) async =>
      clientIds[baseUrl.toString()] = clientId;

  @override
  Future<void> deleteClientId(Uri baseUrl) async =>
      clientIds.remove(baseUrl.toString());
}

/// Baut ein unsigniertes JWT mit gegebenem Payload (nur für Tests).
String fakeJwt(Map<String, dynamic> payload) {
  String enc(Object o) =>
      base64Url.encode(utf8.encode(jsonEncode(o))).replaceAll('=', '');
  return '${enc({'alg': 'RS256', 'typ': 'JWT'})}.${enc(payload)}.sig';
}
