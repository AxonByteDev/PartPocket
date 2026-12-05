import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'credentials.dart';
import 'session_store.dart';

final sessionStoreProvider = Provider<SessionStore>(
  (ref) => SecureSessionStore(),
);

class SessionState {
  const SessionState({this.session, this.expired = false});

  final Session? session;

  /// `true`, wenn die Sitzung serverseitig ungültig wurde (Refresh-Token
  /// abgelaufen/widerrufen). Die UI zeigt dann einen Hinweis.
  final bool expired;

  bool get isLoggedIn => session != null;
}

/// Quelle der Wahrheit für "angemeldet / nicht angemeldet".
class SessionController extends AsyncNotifier<SessionState> {
  SessionStore get _store => ref.read(sessionStoreProvider);

  @override
  Future<SessionState> build() async =>
      SessionState(session: await _store.loadActiveSession());

  /// Nach erfolgreichem Login (Sitzung ist bereits gespeichert).
  void signedIn(Session session) =>
      state = AsyncData(SessionState(session: session));

  Future<void> logout() async {
    await _store.clearSession();
    state = const AsyncData(SessionState());
  }

  Future<void> expire() async {
    await _store.clearSession();
    state = const AsyncData(SessionState(expired: true));
  }

  /// Nach Token-Erneuerung: speichern, Zustand aktualisieren.
  Future<void> updateCredentials(Credentials credentials) async {
    final current = state.value?.session;
    if (current == null) return;
    await _store.updateCredentials(current.profile.id, credentials);
    state = AsyncData(
      SessionState(session: current.copyWith(credentials: credentials)),
    );
  }
}

final sessionControllerProvider =
    AsyncNotifierProvider<SessionController, SessionState>(
      SessionController.new,
    );
