import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_providers.dart';
import '../api/models/partdb_info.dart';
import '../demo/demo_server.dart';
import '../config/server_profile.dart';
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
  void signedIn(Session session) {
    ref.read(addServerModeProvider.notifier).set(false);
    state = AsyncData(SessionState(session: session));
  }

  /// Demo mit eingebauten Beispieldaten starten (nichts wird gespeichert).
  void startDemo() {
    ref.read(addServerModeProvider.notifier).set(false);
    state = AsyncData(SessionState(session: demoSession));
  }

  /// Abmelden vom aktiven Server. Sind weitere Server gespeichert, wird
  /// zum nächsten gewechselt.
  Future<void> logout() async {
    final id = state.value?.session?.profile.id;
    if (id == demoProfileId) {
      // Demo beenden: gespeicherte Server bleiben unberührt.
      state = AsyncData(SessionState(session: await _activateFirst()));
      return;
    }
    if (id != null) await ref.read(apiCacheFactoryProvider)(id).clear();
    await _store.clearSession();
    state = AsyncData(SessionState(session: await _activateFirst()));
  }

  Future<void> expire() async {
    await _store.clearSession();
    state = const AsyncData(SessionState(expired: true));
  }

  /// Zu einem anderen gespeicherten Server wechseln.
  Future<void> switchTo(String profileId) async {
    final session = await _store.activate(profileId);
    if (session != null) state = AsyncData(SessionState(session: session));
  }

  /// Gespeicherten (nicht aktiven) Server entfernen.
  Future<void> removeProfile(String profileId) async {
    if (state.value?.session?.profile.id == profileId) return logout();
    await ref.read(apiCacheFactoryProvider)(profileId).clear();
    await _store.removeProfile(profileId);
    ref.invalidate(profilesProvider);
  }

  Future<Session?> _activateFirst() async {
    for (final p in await _store.loadProfiles()) {
      final s = await _store.activate(p.id);
      if (s != null) return s;
    }
    return null;
  }

  /// Übernimmt aktuelle Angaben aus `/api/info` (Version, Titel) ins aktive
  /// Profil. Bisher wurden sie nur beim Login gespeichert und blieben nach
  /// einem Update des Servers veraltet.
  ///
  /// Liefert die bisherige Version, wenn sich die Version geändert hat
  /// (für den Hinweis „Part-DB wurde aktualisiert“), sonst `null`.
  Future<String?> applyServerInfo(PartDbInfo info) async {
    final current = state.value?.session;
    if (current == null || current.profile.id == demoProfileId) return null;
    final p = current.profile;
    if (p.serverVersion == info.version && p.displayName == info.title) {
      return null;
    }
    await _store.updateProfile(
      p.copyWith(serverVersion: info.version, displayName: info.title),
    );
    // Sitzung könnte inzwischen gewechselt haben; neuesten Stand ergänzen.
    final now = state.value?.session;
    if (now == null || now.profile.id != p.id) return null;
    final updated = now.profile.copyWith(
      serverVersion: info.version,
      displayName: info.title,
    );
    state = AsyncData(SessionState(session: now.copyWith(profile: updated)));
    final old = p.serverVersion;
    return old != null && old != info.version ? old : null;
  }

  /// Abgewählte Anbieter für das aktive Profil merken.
  Future<void> setDeselectedProviders(Set<String> keys) async {
    final current = state.value?.session;
    if (current == null) return;
    final updated = current.profile.copyWith(deselectedProviders: {...keys});
    if (current.profile.id != demoProfileId) {
      await _store.updateProfile(updated);
    }
    final now = state.value?.session;
    if (now == null || now.profile.id != updated.id) return;
    state = AsyncData(SessionState(session: now.copyWith(profile: updated)));
  }

  /// Nach Token-Erneuerung: speichern, Zustand aktualisieren.
  Future<void> updateCredentials(Credentials credentials) async {
    final current = state.value?.session;
    if (current == null || current.profile.id == demoProfileId) return;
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

/// Alle gespeicherten Server; aktualisiert sich bei jedem Sitzungswechsel.
final profilesProvider = FutureProvider<List<ServerProfile>>((ref) {
  ref.watch(sessionControllerProvider);
  return ref.read(sessionStoreProvider).loadProfiles();
});

/// `true`, solange der Benutzer angemeldet ist und einen weiteren Server
/// hinzufügt (dann sind die Login-Seiten erreichbar).
class AddServerMode extends Notifier<bool> {
  @override
  bool build() => false;
  void set(bool value) => state = value;
}

final addServerModeProvider = NotifierProvider<AddServerMode, bool>(
  AddServerMode.new,
);
