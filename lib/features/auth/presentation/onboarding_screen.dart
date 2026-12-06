import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/session_controller.dart';
import '../../../core/ui/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../application/login_controller.dart';

/// Schritt 1: Server-Adresse eingeben und prüfen.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  static const serverFieldKey = Key('onboarding.server');
  static const connectButtonKey = Key('onboarding.connect');
  static const demoButtonKey = Key('onboarding.demo');

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    FocusScope.of(context).unfocus();
    final ok = await ref
        .read(loginControllerProvider.notifier)
        .checkServer(_controller.text);
    if (ok && mounted) context.push('/login');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final state = ref.watch(loginControllerProvider);
    final expired =
        ref.watch(sessionControllerProvider).value?.expired ?? false;
    final theme = Theme.of(context);
    final adding = ref.watch(addServerModeProvider);

    return Scaffold(
      appBar: adding
          ? AppBar(
              leading: IconButton(
                tooltip: l.addServerCancel,
                icon: const Icon(Icons.close),
                onPressed: () {
                  ref.read(addServerModeProvider.notifier).set(false);
                  context.go('/account');
                },
              ),
            )
          : null,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Icon(
                    Icons.memory,
                    size: 64,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l.appTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium,
                  ),
                  Text(
                    l.appSubtitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 32),
                  if (expired) ...[
                    InfoBanner(l.sessionExpired, icon: Icons.lock_clock),
                    const SizedBox(height: 16),
                  ],
                  Text(l.onboardingHeadline, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(l.onboardingIntro),
                  const SizedBox(height: 16),
                  TextField(
                    key: OnboardingScreen.serverFieldKey,
                    controller: _controller,
                    enabled: !state.busy,
                    keyboardType: TextInputType.url,
                    autocorrect: false,
                    enableSuggestions: false,
                    textInputAction: TextInputAction.go,
                    onSubmitted: (_) => _connect(),
                    decoration: InputDecoration(
                      labelText: l.serverFieldLabel,
                      hintText: l.serverFieldHint,
                      prefixText: 'https://',
                      prefixIcon: const Icon(Icons.dns_outlined),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (state.error != null) ...[
                    ErrorBanner(state.error!),
                    const SizedBox(height: 16),
                  ],
                  FilledButton.icon(
                    key: OnboardingScreen.connectButtonKey,
                    onPressed: state.busy ? null : _connect,
                    icon: state.busy
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.link),
                    label: Text(
                      state.busy ? l.checkingServer : l.connectButton,
                    ),
                  ),
                  if (!adding) ...[
                    const SizedBox(height: 32),
                    const Divider(),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      key: OnboardingScreen.demoButtonKey,
                      onPressed: state.busy
                          ? null
                          : () => ref
                                .read(sessionControllerProvider.notifier)
                                .startDemo(),
                      icon: const Icon(Icons.play_circle_outline),
                      label: Text(l.demoButton),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l.demoHint,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodySmall,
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
}
