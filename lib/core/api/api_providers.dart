import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/session_controller.dart';
import '../auth/token_manager.dart';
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

/// Zentrale API-Fassade. `null`, wenn nicht angemeldet.
final partDbApiProvider = Provider<PartDbApi?>((ref) {
  final dio = ref.watch(authenticatedDioProvider);
  return dio == null ? null : PartDbApi(dio);
});
