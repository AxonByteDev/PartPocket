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
  });

  factory ServerProfile.fromJson(Map<String, dynamic> json) => ServerProfile(
        id: json['id'] as String,
        baseUrl: Uri.parse(json['base_url'] as String),
        displayName: json['display_name'] as String?,
        userName: json['user_name'] as String?,
        serverVersion: json['server_version'] as String?,
      );

  final String id;
  final Uri baseUrl;

  /// Titel der Instanz laut `/api/info`.
  final String? displayName;
  final String? userName;
  final String? serverVersion;

  String get host => baseUrl.host;

  ServerProfile copyWith({
    String? displayName,
    String? userName,
    String? serverVersion,
  }) =>
      ServerProfile(
        id: id,
        baseUrl: baseUrl,
        displayName: displayName ?? this.displayName,
        userName: userName ?? this.userName,
        serverVersion: serverVersion ?? this.serverVersion,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'base_url': baseUrl.toString(),
        'display_name': displayName,
        'user_name': userName,
        'server_version': serverVersion,
      };
}
