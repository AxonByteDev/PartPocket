import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/server_profile.dart';
import 'credentials.dart';

/// Aktive Sitzung: Server + Zugangsdaten.
class Session {
  const Session({required this.profile, required this.credentials});

  final ServerProfile profile;
  final Credentials credentials;

  Session copyWith({ServerProfile? profile, Credentials? credentials}) =>
      Session(
        profile: profile ?? this.profile,
        credentials: credentials ?? this.credentials,
      );
}

/// Persistenz von Sitzung und OAuth-Client-Registrierungen.
abstract interface class SessionStore {
  Future<Session?> loadActiveSession();
  Future<void> saveSession(Session session);
  Future<void> updateCredentials(String profileId, Credentials credentials);

  /// Aktualisiert die gespeicherten Profildaten (z. B. Server-Version nach
  /// einem Update von Part-DB). Unbekannte Profile werden ignoriert.
  Future<void> updateProfile(ServerProfile profile);

  /// Entfernt das aktive Profil (Logout) samt Zugangsdaten.
  Future<void> clearSession();

  /// Alle gespeicherten Server (mehrere Profile).
  Future<List<ServerProfile>> loadProfiles();

  /// Macht ein gespeichertes Profil aktiv und liefert dessen Sitzung.
  Future<Session?> activate(String profileId);

  /// Entfernt ein (nicht zwingend aktives) Profil samt Zugangsdaten.
  Future<void> removeProfile(String profileId);

  /// Per Dynamic Client Registration erhaltene `client_id` je Server.
  /// Bleibt beim Logout erhalten (sie ist nicht geheim), damit nicht bei
  /// jedem Login ein neuer Client auf dem Server angelegt wird.
  Future<String?> loadClientId(Uri baseUrl);
  Future<void> saveClientId(Uri baseUrl, String clientId);
  Future<void> deleteClientId(Uri baseUrl);
}

/// Implementierung über iOS-Keychain / Android-Keystore.
class SecureSessionStore implements SessionStore {
  SecureSessionStore([FlutterSecureStorage? storage])
    : _storage =
          storage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  final FlutterSecureStorage _storage;

  static const _activeKey = 'active_profile_id';
  static const _indexKey = 'profile_ids';
  static String _profileKey(String id) => 'profile.$id';
  static String _credentialsKey(String id) => 'credentials.$id';
  static String _clientKey(Uri baseUrl) => 'oauth_client.$baseUrl';

  @override
  Future<Session?> loadActiveSession() async {
    final id = await _storage.read(key: _activeKey);
    if (id == null) return null;
    final session = await _load(id);
    // Beschädigte Daten -> wie abgemeldet behandeln.
    if (session == null) await clearSession();
    return session;
  }

  @override
  Future<void> saveSession(Session session) async {
    final id = session.profile.id;
    await _storage.write(
      key: _profileKey(id),
      value: jsonEncode(session.profile.toJson()),
    );
    await _storage.write(
      key: _credentialsKey(id),
      value: jsonEncode(session.credentials.toJson()),
    );
    await _storage.write(key: _activeKey, value: id);
    final ids = await _ids();
    if (!ids.contains(id)) await _writeIds([...ids, id]);
  }

  Future<List<String>> _ids() async {
    final raw = await _storage.read(key: _indexKey);
    final ids = <String>[];
    if (raw != null) {
      try {
        ids.addAll((jsonDecode(raw) as List).whereType<String>());
      } on Object {
        // ignorieren, wird neu geschrieben
      }
    }
    // Ältere Versionen kannten nur ein aktives Profil ohne Index.
    final active = await _storage.read(key: _activeKey);
    if (active != null && !ids.contains(active)) ids.insert(0, active);
    return ids;
  }

  Future<void> _writeIds(List<String> ids) =>
      _storage.write(key: _indexKey, value: jsonEncode(ids));

  Future<Session?> _load(String id) async {
    final profileJson = await _storage.read(key: _profileKey(id));
    final credJson = await _storage.read(key: _credentialsKey(id));
    if (profileJson == null || credJson == null) return null;
    try {
      return Session(
        profile: ServerProfile.fromJson(
          jsonDecode(profileJson) as Map<String, dynamic>,
        ),
        credentials: Credentials.fromJson(
          jsonDecode(credJson) as Map<String, dynamic>,
        ),
      );
    } on Object {
      return null;
    }
  }

  @override
  Future<List<ServerProfile>> loadProfiles() async {
    final result = <ServerProfile>[];
    for (final id in await _ids()) {
      final s = await _load(id);
      if (s != null) result.add(s.profile);
    }
    return result;
  }

  @override
  Future<Session?> activate(String profileId) async {
    final s = await _load(profileId);
    if (s != null) await _storage.write(key: _activeKey, value: profileId);
    return s;
  }

  @override
  Future<void> removeProfile(String profileId) async {
    await _storage.delete(key: _credentialsKey(profileId));
    await _storage.delete(key: _profileKey(profileId));
    await _writeIds((await _ids())..remove(profileId));
    if (await _storage.read(key: _activeKey) == profileId) {
      await _storage.delete(key: _activeKey);
    }
  }

  @override
  Future<void> updateCredentials(String profileId, Credentials credentials) =>
      _storage.write(
        key: _credentialsKey(profileId),
        value: jsonEncode(credentials.toJson()),
      );

  @override
  Future<void> updateProfile(ServerProfile profile) async {
    final key = _profileKey(profile.id);
    if (await _storage.read(key: key) == null) return;
    await _storage.write(key: key, value: jsonEncode(profile.toJson()));
  }

  @override
  Future<void> clearSession() async {
    final id = await _storage.read(key: _activeKey);
    if (id != null) await removeProfile(id);
    await _storage.delete(key: _activeKey);
  }

  @override
  Future<String?> loadClientId(Uri baseUrl) =>
      _storage.read(key: _clientKey(baseUrl));

  @override
  Future<void> saveClientId(Uri baseUrl, String clientId) =>
      _storage.write(key: _clientKey(baseUrl), value: clientId);

  @override
  Future<void> deleteClientId(Uri baseUrl) =>
      _storage.delete(key: _clientKey(baseUrl));
}
