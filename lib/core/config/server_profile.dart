/// Ein Part-DB-Server, mit dem die App verbunden ist.
///
/// Vorbereitet für mehrere Profile: [id] identifiziert das Profil, alle
/// profilbezogenen Daten (Tokens, später Cache) werden darüber geschlüsselt.
class ServerProfile {
  const ServerProfile({
    required this.id,
    required this.baseUrl,
    this.displayName,
    this.userName,
    this.serverVersion,
    this.deselectedProviders = const {},
  });

  factory ServerProfile.fromJson(Map<String, dynamic> json) => ServerProfile(
    id: json['id'] as String,
    baseUrl: Uri.parse(json['base_url'] as String),
    displayName: json['display_name'] as String?,
    userName: json['user_name'] as String?,
    serverVersion: json['server_version'] as String?,
    deselectedProviders: {
      ...?(json['deselected_providers'] as List?)?.whereType<String>(),
    },
  );

  final String id;
  final Uri baseUrl;

  /// Titel der Instanz laut `/api/info`.
  final String? displayName;
  final String? userName;
  final String? serverVersion;

  /// Anbieter (Schlüssel), die der Nutzer bei „Bauteil aus Anbieterdaten“
  /// abgewählt hat. Wird je Server gemerkt.
  final Set<String> deselectedProviders;

  String get host => baseUrl.host;

  ServerProfile copyWith({
    String? displayName,
    String? userName,
    String? serverVersion,
    Set<String>? deselectedProviders,
  }) => ServerProfile(
    id: id,
    baseUrl: baseUrl,
    displayName: displayName ?? this.displayName,
    userName: userName ?? this.userName,
    serverVersion: serverVersion ?? this.serverVersion,
    deselectedProviders: deselectedProviders ?? this.deselectedProviders,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'base_url': baseUrl.toString(),
    'display_name': displayName,
    'user_name': userName,
    'server_version': serverVersion,
    if (deselectedProviders.isNotEmpty)
      'deselected_providers': deselectedProviders.toList()..sort(),
  };
}
