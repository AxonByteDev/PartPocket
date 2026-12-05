import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/api/api_failure.dart';
import '../../../core/auth/session_controller.dart';
import '../data/auth_repository.dart';
import '../data/oauth_login_service.dart';
import '../data/server_discovery.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  final dio = ref.watch(plainDioProvider);
  final store = ref.watch(sessionStoreProvider);
  return AuthRepository(
    store: store,
    discovery: ServerDiscoveryService(dio),
    oauth: OAuthLoginService(dio: dio, store: store),
    tokenDioFactory: AuthRepository.defaultTokenDio,
  );
});

class LoginState {
  const LoginState({
    this.server,
    this.busy = false,
    this.error,
    this.needsClientId = false,
  });

  final ServerDiscovery? server;
  final bool busy;

  /// [ApiFailure], `InvalidServerUrlException` oder sonstiger Fehler.
  final Object? error;

  /// OAuth aktiv, aber keine Selbstregistrierung → Client-ID abfragen.
  final bool needsClientId;

  LoginState copyWith({
    ServerDiscovery? server,
    bool? busy,
    Object? error,
    bool clearError = false,
    bool? needsClientId,
  }) =>
      LoginState(
        server: server ?? this.server,
        busy: busy ?? this.busy,
        error: clearError ? null : (error ?? this.error),
        needsClientId: needsClientId ?? this.needsClientId,
      );
}

class LoginController extends Notifier<LoginState> {
  AuthRepository get _repo => ref.read(authRepositoryProvider);

  @override
  LoginState build() => const LoginState();

  /// Gibt `true` zurück, wenn der Server geprüft und nutzbar ist.
  Future<bool> checkServer(String input) async {
    state = const LoginState(busy: true);
    try {
      final server = await _repo.checkServer(input);
      state = LoginState(server: server);
      return true;
    } on Object catch (e) {
      state = LoginState(error: e);
      return false;
    }
  }

  Future<void> loginWithOAuth({String? manualClientId}) async {
    final server = state.server;
    if (server == null) return;
    state = state.copyWith(busy: true, clearError: true);
    try {
      final session = await _repo.loginWithOAuth(server,
          manualClientId: manualClientId);
      state = state.copyWith(busy: false, needsClientId: false);
      ref.read(sessionControllerProvider.notifier).signedIn(session);
    } on ClientIdRequiredException {
      state = state.copyWith(busy: false, needsClientId: true);
    } on LoginCancelledFailure {
      state = state.copyWith(busy: false);
    } on Object catch (e) {
      state = state.copyWith(busy: false, error: e);
    }
  }

  Future<void> loginWithApiToken(String token) async {
    final server = state.server;
    if (server == null) return;
    state = state.copyWith(busy: true, clearError: true);
    try {
      final session = await _repo.loginWithApiToken(server.baseUrl, token);
      state = state.copyWith(busy: false);
      ref.read(sessionControllerProvider.notifier).signedIn(session);
    } on Object catch (e) {
      state = state.copyWith(busy: false, error: e);
    }
  }

  void reset() => state = const LoginState();
}

final loginControllerProvider =
    NotifierProvider<LoginController, LoginState>(LoginController.new);
