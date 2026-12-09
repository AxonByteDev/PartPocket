import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/credentials.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/config/server_profile.dart';
import '../application/server_info_refresh.dart';
import '../../../l10n/app_localizations.dart';

/// Konto: Anzeige von Benutzer/Server, Logout.
class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  @override
  void initState() {
    super.initState();
    // Server-Version usw. bei jedem Öffnen neu abfragen: Nach einem Update
    // von Part-DB soll hier nicht die Version vom Login stehen bleiben.
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshServerInfo());
  }

  Future<void> _refreshServerInfo() async {
    final update = await refreshServerInfo(ref);
    if (update == null || !mounted) return;
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l.serverUpdated(update.to, update.from))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final session = ref.watch(sessionControllerProvider).value?.session;
    if (session == null) return const Scaffold();
    final profile = session.profile;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l.navAccount)),
      body: RefreshIndicator(
        onRefresh: _refreshServerInfo,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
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
            const SizedBox(height: 24),
            _ServersCard(activeId: profile.id),
            const SizedBox(height: 24),
            if (ref.watch(isDemoProvider))
              FilledButton.icon(
                key: const Key('demo.end'),
                onPressed: () =>
                    ref.read(sessionControllerProvider.notifier).logout(),
                icon: const Icon(Icons.stop_circle_outlined),
                label: Text(l.demoEnd),
              )
            else
              OutlinedButton.icon(
                onPressed: () => _confirmLogout(context, ref),
                icon: const Icon(Icons.logout),
                label: Text(l.logoutButton),
              ),
          ],
        ),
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
            child: Text(l.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l.logoutButton),
          ),
        ],
      ),
    );
    if (ok ?? false) {
      await ref.read(sessionControllerProvider.notifier).logout();
    }
  }
}

/// Gespeicherte Server: wechseln, hinzufügen, entfernen.
class _ServersCard extends ConsumerWidget {
  const _ServersCard({required this.activeId});
  final String activeId;

  String _name(ServerProfile p) => p.displayName?.isNotEmpty == true
      ? '${p.displayName} (${p.host})'
      : p.host;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final profiles = ref.watch(profilesProvider).value ?? const [];
    final ctrl = ref.read(sessionControllerProvider.notifier);

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              l.serversTitle,
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          for (final p in profiles)
            ListTile(
              key: Key('server.${p.id}'),
              leading: Icon(
                p.id == activeId
                    ? Icons.radio_button_checked
                    : Icons.radio_button_unchecked,
              ),
              title: Text(_name(p)),
              subtitle: Text(
                [
                  if (p.userName != null) p.userName!,
                  if (p.id == activeId) l.activeServer,
                ].join(' · '),
              ),
              onTap: p.id == activeId
                  ? null
                  : () async {
                      final messenger = ScaffoldMessenger.of(context);
                      final router = GoRouter.of(context);
                      await ctrl.switchTo(p.id);
                      router.go('/parts');
                      messenger.showSnackBar(
                        SnackBar(content: Text(l.switchedServer(_name(p)))),
                      );
                    },
              trailing: p.id == activeId
                  ? null
                  : IconButton(
                      tooltip: l.removeServer,
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        final ok = await showDialog<bool>(
                          context: context,
                          builder: (context) => AlertDialog(
                            content: Text(l.removeServerConfirm(_name(p))),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(context, false),
                                child: Text(l.cancelButton),
                              ),
                              FilledButton(
                                onPressed: () => Navigator.pop(context, true),
                                child: Text(l.removeServer),
                              ),
                            ],
                          ),
                        );
                        if (ok ?? false) await ctrl.removeProfile(p.id);
                      },
                    ),
            ),
          ListTile(
            key: const Key('server.add'),
            leading: const Icon(Icons.add),
            title: Text(l.addServer),
            onTap: () {
              ref.read(addServerModeProvider.notifier).set(true);
              context.go('/onboarding');
            },
          ),
        ],
      ),
    );
  }
}
