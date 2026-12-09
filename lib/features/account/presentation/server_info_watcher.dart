import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../../../l10n/app_localizations.dart';
import '../application/server_info_refresh.dart';

/// Prüft beim Start und bei jedem Serverwechsel die Part-DB-Version und
/// zeigt einmal einen Hinweis, wenn der Server aktualisiert wurde.
class ServerInfoWatcher extends ConsumerStatefulWidget {
  const ServerInfoWatcher({super.key, required this.child});
  final Widget child;

  @override
  ConsumerState<ServerInfoWatcher> createState() => _ServerInfoWatcherState();
}

class _ServerInfoWatcherState extends ConsumerState<ServerInfoWatcher> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _check());
  }

  Future<void> _check() async {
    if (!mounted) return;
    final update = await refreshServerInfo(ref);
    if (update == null || !mounted) return;
    final l = AppLocalizations.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        key: const Key('server.updated'),
        content: Text(l.serverUpdated(update.to, update.from)),
        duration: const Duration(seconds: 6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(activeProfileIdProvider, (prev, next) {
      if (next != null && prev != next) _check();
    });
    return widget.child;
  }
}
