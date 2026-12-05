import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/ui/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../application/login_controller.dart';
import '../data/auth_repository.dart';
import '../data/oauth_login_service.dart';

/// Schritt 3/4: Anmeldung per OAuth2 oder API-Token.
class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  bool _showTokenForm = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final state = ref.watch(loginControllerProvider);
    final server = state.server;
    final theme = Theme.of(context);

    ref.listen(loginControllerProvider.select((s) => s.needsClientId), (
      prev,
      next,
    ) {
      if (next && prev != true) _askClientId();
    });

    if (server == null) {
      // z. B. nach Hot-Restart: zurück zum Onboarding.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.go('/onboarding');
      });
      return const Scaffold();
    }

    final oauth = server.oauth;
    final tokenMode = _showTokenForm || oauth == null;

    return Scaffold(
      appBar: AppBar(title: Text(l.loginHeadline)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: ListTile(
                      leading: const Icon(Icons.dns_outlined),
                      title: Text(server.baseUrl.host),
                      subtitle: server.publicInfo != null
                          ? Text(l.serverVersion(server.publicInfo!.version))
                          : null,
                      trailing: TextButton(
                        onPressed: state.busy ? null : () => context.pop(),
                        child: Text(l.changeServer),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (oauth?.upgradedToHttps ?? false) ...[
                    InfoBanner(
                      l.httpsUpgradeWarning,
                      icon: Icons.warning_amber,
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (oauth == null) ...[
                    InfoBanner(
                      server.oauthError != null
                          ? l.oauthMisconfigured
                          : l.oauthNotAvailable,
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (state.error != null) ...[
                    ErrorBanner(state.error!),
                    const SizedBox(height: 16),
                  ],
                  if (!tokenMode) ...[
                    Text(
                      l.oauthLoginExplanation,
                      style: theme.textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: state.busy
                          ? null
                          : () => ref
                                .read(loginControllerProvider.notifier)
                                .loginWithOAuth(),
                      icon: state.busy
                          ? const SizedBox.square(
                              dimension: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Icon(Icons.login),
                      label: Text(l.oauthLoginButton),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: state.busy
                          ? null
                          : () => setState(() => _showTokenForm = true),
                      child: Text(l.useApiTokenInstead),
                    ),
                  ] else ...[
                    const _ApiTokenForm(),
                    if (oauth != null)
                      TextButton(
                        onPressed: state.busy
                            ? null
                            : () => setState(() => _showTokenForm = false),
                        child: Text(l.useOAuthInstead),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _askClientId() async {
    final l = AppLocalizations.of(context);
    final controller = TextEditingController();
    final clientId = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l.clientIdTitle),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l.clientIdExplanation),
              const SizedBox(height: 8),
              SelectableText(
                l.clientIdRedirect(OAuthConfig.redirectUrl),
                style: const TextStyle(fontFamily: 'monospace'),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: controller,
                autocorrect: false,
                decoration: InputDecoration(labelText: l.clientIdFieldLabel),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l.cancelButton),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text),
            child: Text(l.continueButton),
          ),
        ],
      ),
    );
    controller.dispose();
    if (clientId != null && clientId.trim().isNotEmpty) {
      await ref
          .read(loginControllerProvider.notifier)
          .loginWithOAuth(manualClientId: clientId);
    }
  }
}

class _ApiTokenForm extends ConsumerStatefulWidget {
  const _ApiTokenForm();

  @override
  ConsumerState<_ApiTokenForm> createState() => _ApiTokenFormState();
}

class _ApiTokenFormState extends ConsumerState<_ApiTokenForm> {
  final _controller = TextEditingController();
  String? _formatError;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    if (data?.text != null) _controller.text = data!.text!.trim();
  }

  Future<void> _scan() async {
    final result = await context.push<String>('/login/scan');
    if (result != null) {
      _controller.text = result;
      await _submit();
    }
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    final token = extractApiToken(_controller.text);
    setState(
      () => _formatError = token == null ? l.apiTokenInvalidFormat : null,
    );
    if (token == null) return;
    _controller.text = token;
    await ref.read(loginControllerProvider.notifier).loginWithApiToken(token);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final busy = ref.watch(loginControllerProvider.select((s) => s.busy));
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l.apiTokenHeadline, style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        Text(l.apiTokenHowTo, style: theme.textTheme.bodySmall),
        const SizedBox(height: 16),
        TextField(
          controller: _controller,
          enabled: !busy,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            labelText: l.apiTokenFieldLabel,
            hintText: l.apiTokenFieldHint,
            errorText: _formatError,
            prefixIcon: const Icon(Icons.key),
            suffixIcon: IconButton(
              tooltip: l.pasteButton,
              icon: const Icon(Icons.content_paste),
              onPressed: busy ? null : _paste,
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: busy ? null : _scan,
          icon: const Icon(Icons.qr_code_scanner),
          label: Text(l.scanQrButton),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: busy ? null : _submit,
          icon: busy
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.login),
          label: Text(l.signInButton),
        ),
      ],
    );
  }
}
