import 'package:dio/dio.dart';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../auth/session_controller.dart';
import '../auth/token_manager.dart';
import 'api_cache.dart';
import 'auth_interceptor.dart';
import 'dio_factory.dart';
import 'partdb_api.dart';

/// dio ohne Authentifizierung (Server-Prüfung, OAuth-Registrierung,
/// Token-Refresh).
final plainDioProvider = Provider<Dio>((ref) => createDio());

/// Profil-ID der aktiven Sitzung. Ändert sich NICHT bei Token-Erneuerung,
/// sodass die dio-Instanz samt TokenManager erhalten bleibt.
final _activeProfileIdProvider = Provider<String?>(
  (ref) => ref.watch(
    sessionControllerProvider.select((s) => s.value?.session?.profile.id),
  ),
);

/// Authentifizierte dio-Instanz für die aktive Sitzung.
final authenticatedDioProvider = Provider<Dio?>((ref) {
  final profileId = ref.watch(_activeProfileIdProvider);
  if (profileId == null) return null;
  final session = ref.read(sessionControllerProvider).value!.session!;
  final controller = ref.read(sessionControllerProvider.notifier);

  final dio = createDio(baseUrl: session.profile.baseUrl);
  final tokens = TokenManager(
    credentials: session.credentials,
    refresher: TokenRefresher(ref.read(plainDioProvider)),
    onCredentialsChanged: controller.updateCredentials,
    onSessionExpired: controller.expire,
  );
  dio.interceptors.add(AuthInterceptor(tokens, dio));
  ref.onDispose(dio.close);
  return dio;
});

/// Offline-Zwischenspeicher je Server-Profil.
final apiCacheFactoryProvider = Provider<ApiCache Function(String profileId)>(
  (ref) =>
      (profileId) => FileApiCache(
        // Caches-Verzeichnis: wird nicht in iCloud-/iTunes-Backups
        // übernommen (Android: Backup ist ohnehin deaktiviert).
        () => getApplicationCacheDirectory().then(
          (d) => Directory(
            '${d.path}/api_cache/${sha1.convert(utf8.encode(profileId))}',
          ),
        ),
      ),
);

/// Zeitpunkt der angezeigten gespeicherten Daten, solange der Server nicht
/// erreichbar ist; sonst `null`.
class OfflineStatus extends Notifier<DateTime?> {
  @override
  DateTime? build() {
    ref.watch(_activeProfileIdProvider);
    return null;
  }

  void set(DateTime? cachedAt) {
    if (state != cachedAt) state = cachedAt;
  }
}

final offlineStatusProvider = NotifierProvider<OfflineStatus, DateTime?>(
  OfflineStatus.new,
);

/// Zentrale API-Fassade. `null`, wenn nicht angemeldet.
final partDbApiProvider = Provider<PartDbApi?>((ref) {
  final dio = ref.watch(authenticatedDioProvider);
  final profileId = ref.watch(_activeProfileIdProvider);
  if (dio == null || profileId == null) return null;
  final offline = ref.read(offlineStatusProvider.notifier);
  return PartDbApi(
    dio,
    cache: ref.watch(apiCacheFactoryProvider)(profileId),
    // Nicht während eines Provider-Builds ändern.
    onOfflineChanged: (t) => Future.microtask(() => offline.set(t)),
  );
});
