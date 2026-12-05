import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/credentials.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/ui/failure_messages.dart';
import '../../../l10n/app_localizations.dart';

/// Schritt 5: Anzeige von Benutzer/Server, Logout.
/// Wird mit den MVP-Funktionen zur eigentlichen Startseite ausgebaut.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionControllerProvider).value?.session;
    if (session == null) return const Scaffold();
    final profile = session.profile;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l.appTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(
                    profile.userName != null
                        ? l.loggedInAs(profile.userName!)
                        : l.loggedIn,
                    style: theme.textTheme.titleMedium,
                  ),
                  subtitle: Text(profile.displayName ?? profile.host),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.dns_outlined),
                  title: Text(l.serverLabel),
                  subtitle: Text(profile.baseUrl.toString()),
                ),
                if (profile.serverVersion != null)
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text(l.versionLabel),
                    subtitle: Text(l.serverVersion(profile.serverVersion!)),
                  ),
                ListTile(
                  leading: const Icon(Icons.verified_user_outlined),
                  title: Text(l.authMethodLabel),
                  subtitle: Text(switch (session.credentials) {
                    OAuthCredentials() => l.authMethodOAuth,
                    ApiTokenCredentials() => l.authMethodApiToken,
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          InfoBanner(l.comingSoon),
          const SizedBox(height: 24),
          OutlinedButton.icon(
            onPressed: () => _confirmLogout(context, ref),
            icon: const Icon(Icons.logout),
            label: Text(l.logoutButton),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final l = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.logoutConfirmTitle),
        content: Text(l.logoutConfirmBody),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(l.cancelButton)),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: Text(l.logoutButton)),
        ],
      ),
    );
    if (ok ?? false) await ref.read(sessionControllerProvider.notifier).logout();
  }
}
