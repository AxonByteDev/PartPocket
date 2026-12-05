import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../api/api_failure.dart';
import '../util/server_url.dart';

/// Übersetzt Fehler aus der API-/Auth-Schicht in verständliche Texte.
String failureMessage(AppLocalizations l, Object error) => switch (error) {
  InvalidServerUrlException(reason: InvalidServerUrlReason.empty) =>
    l.errorUrlEmpty,
  InvalidServerUrlException(
    reason: InvalidServerUrlReason.insecureScheme ||
        InvalidServerUrlReason.unsupportedScheme,
  ) =>
    l.errorUrlInsecure,
  InvalidServerUrlException() => l.errorUrlInvalid,
  ServerUnreachableFailure() => l.errorUnreachable,
  CertificateFailure() => l.errorCertificate,
  NotPartDbFailure() => l.errorNotPartDb,
  ApiUnavailableFailure() => l.errorApiUnavailable,
  UnauthorizedFailure() => l.errorUnauthorized,
  ForbiddenFailure() => l.errorForbidden,
  NotFoundFailure() => l.errorNotFound,
  ServerErrorFailure(:final statusCode) => l.errorServer(statusCode),
  InsecureOAuthConfigFailure() => l.errorOAuthConfig,
  OAuthFailure() => l.errorOAuth,
  _ => l.errorUnknown,
};

String? failureDetail(Object error) => switch (error) {
  ApiFailure(:final detail) => detail,
  InvalidServerUrlException() => null,
  _ => error.toString(),
};

/// Fehlerbox mit optionalen technischen Details.
class ErrorBanner extends StatelessWidget {
  const ErrorBanner(this.error, {super.key});

  final Object error;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final detail = failureDetail(error);
    return Card(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.error_outline, color: scheme.onErrorContainer),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    failureMessage(l, error),
                    style: TextStyle(color: scheme.onErrorContainer),
                  ),
                ),
              ],
            ),
            if (detail != null && detail.isNotEmpty)
              Theme(
                data: Theme.of(
                  context,
                ).copyWith(dividerColor: Colors.transparent),
                child: ExpansionTile(
                  tilePadding: EdgeInsets.zero,
                  title: Text(
                    l.showDetails,
                    style: TextStyle(color: scheme.onErrorContainer),
                  ),
                  children: [
                    SelectableText(
                      detail,
                      style: TextStyle(
                        fontSize: 12,
                        color: scheme.onErrorContainer,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Hinweisbox (Info/Warnung).
class InfoBanner extends StatelessWidget {
  const InfoBanner(this.text, {super.key, this.icon = Icons.info_outline});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: scheme.onSecondaryContainer),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: scheme.onSecondaryContainer),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
