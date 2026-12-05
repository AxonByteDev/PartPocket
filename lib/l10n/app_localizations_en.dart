// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'PartPocket';

  @override
  String get appSubtitle => 'Companion for Part-DB';

  @override
  String get onboardingHeadline => 'Connect to your Part-DB';

  @override
  String get onboardingIntro =>
      'Enter the address of your self-hosted Part-DB instance.';

  @override
  String get serverFieldLabel => 'Server address';

  @override
  String get serverFieldHint => 'parts.example.com';

  @override
  String get connectButton => 'Connect';

  @override
  String get checkingServer => 'Checking connection …';

  @override
  String get loginHeadline => 'Sign in';

  @override
  String serverVersion(String version) {
    return 'Part-DB $version';
  }

  @override
  String get changeServer => 'Different server';

  @override
  String get oauthLoginButton => 'Sign in with Part-DB';

  @override
  String get oauthLoginExplanation =>
      'You sign in on your Part-DB login page (including 2FA). The app never sees your password.';

  @override
  String get useApiTokenInstead => 'Use an API token instead';

  @override
  String get useOAuthInstead => 'Back to sign-in with Part-DB';

  @override
  String get oauthNotAvailable =>
      'OAuth sign-in is not enabled on this server. You can sign in with an API token.';

  @override
  String get oauthMisconfigured =>
      'The server reports insecure OAuth addresses. OAuth sign-in is not possible – please use an API token.';

  @override
  String get httpsUpgradeWarning =>
      'Note for admins: the server reports its OAuth addresses with http:// instead of https://. The app uses https:// automatically. This is usually caused by a reverse proxy – set TRUSTED_PROXIES in Part-DB.';

  @override
  String get clientIdTitle => 'Client ID required';

  @override
  String get clientIdExplanation =>
      'This server does not allow automatic app registration. An admin has to create a public client in Part-DB at /tools/oauth_clients and give you its client ID.';

  @override
  String clientIdRedirect(String uri) {
    return 'Redirect URI: $uri';
  }

  @override
  String get clientIdFieldLabel => 'Client ID';

  @override
  String get continueButton => 'Continue';

  @override
  String get cancelButton => 'Cancel';

  @override
  String get apiTokenHeadline => 'Sign in with API token';

  @override
  String get apiTokenFieldLabel => 'API token';

  @override
  String get apiTokenFieldHint => 'tcp_…';

  @override
  String get apiTokenHowTo =>
      'How to create a token: open your user settings in Part-DB and create a new token in the “API tokens” section. Choose at least the “Edit” level so you can change stock.';

  @override
  String get apiTokenInvalidFormat =>
      'This does not look like a Part-DB API token (starts with “tcp_”).';

  @override
  String get scanQrButton => 'Scan QR code';

  @override
  String get pasteButton => 'Paste';

  @override
  String get signInButton => 'Sign in';

  @override
  String get scanTokenTitle => 'Scan token QR code';

  @override
  String get scanTokenHint =>
      'Point the camera at a QR code containing your API token.';

  @override
  String get homeTitle => 'Overview';

  @override
  String loggedInAs(String user) {
    return 'Signed in as $user';
  }

  @override
  String get loggedIn => 'Signed in';

  @override
  String get serverLabel => 'Server';

  @override
  String get versionLabel => 'Version';

  @override
  String get authMethodLabel => 'Sign-in';

  @override
  String get authMethodOAuth => 'OAuth2 (token is renewed automatically)';

  @override
  String get authMethodApiToken => 'API token';

  @override
  String get logoutButton => 'Sign out';

  @override
  String get logoutConfirmTitle => 'Sign out?';

  @override
  String get logoutConfirmBody =>
      'The credentials will be deleted from this device. To also revoke access on the server, remove the app under “Connected apps” in your Part-DB user settings, or delete the API token.';

  @override
  String get comingSoon =>
      'Part search, scanner and stock changes come in the next step.';

  @override
  String get sessionExpired =>
      'Your session has expired. Please sign in again.';

  @override
  String get errorUrlEmpty => 'Please enter a server address.';

  @override
  String get errorUrlInsecure =>
      'For security reasons only HTTPS connections are supported.';

  @override
  String get errorUrlInvalid => 'This is not a valid server address.';

  @override
  String get errorUnreachable =>
      'Server not reachable. Check the address and your internet connection.';

  @override
  String get errorCertificate =>
      'The server\'s certificate is invalid or not trusted (e.g. expired or self-signed). The connection was refused for security reasons.';

  @override
  String get errorNotPartDb => 'No Part-DB instance was found at this address.';

  @override
  String get errorApiUnavailable =>
      'Part-DB found, but the API is not available. The instance may be too old – please update Part-DB.';

  @override
  String get errorUnauthorized =>
      'Sign-in failed: the token is invalid, expired or has been revoked.';

  @override
  String get errorForbidden =>
      'No permission. Your user needs the API permission in Part-DB (“Miscellaneous → API”), or the token needs a higher level.';

  @override
  String get errorNotFound => 'Not found.';

  @override
  String errorServer(int status) {
    return 'The server reported an error (HTTP $status).';
  }

  @override
  String get errorOAuthConfig =>
      'The server\'s OAuth configuration is insecure or incomplete.';

  @override
  String get errorOAuth => 'Sign-in via Part-DB failed.';

  @override
  String get errorUnknown => 'An unexpected error occurred.';

  @override
  String get showDetails => 'Details';
}
