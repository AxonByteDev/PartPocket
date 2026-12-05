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
  Future<void> clearSession();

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
  static String _profileKey(String id) => 'profile.$id';
  static String _credentialsKey(String id) => 'credentials.$id';
  static String _clientKey(Uri baseUrl) => 'oauth_client.$baseUrl';

  @override
  Future<Session?> loadActiveSession() async {
    final id = await _storage.read(key: _activeKey);
    if (id == null) return null;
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
      // Beschädigte Daten -> wie abgemeldet behandeln.
      await clearSession();
      return null;
    }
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
  }

  @override
  Future<void> updateCredentials(String profileId, Credentials credentials) =>
      _storage.write(
        key: _credentialsKey(profileId),
        value: jsonEncode(credentials.toJson()),
      );

  @override
  Future<void> clearSession() async {
    final id = await _storage.read(key: _activeKey);
    if (id != null) {
      await _storage.delete(key: _credentialsKey(id));
      await _storage.delete(key: _profileKey(id));
    }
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
