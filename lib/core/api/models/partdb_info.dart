/// Antwort von `GET /api/info` (Schema `PartDBInfo`).
class PartDbInfo {
  const PartDbInfo({
    required this.version,
    required this.title,
    this.gitCommit,
    this.defaultUri,
    this.baseCurrency,
  });

  factory PartDbInfo.fromJson(Map<String, dynamic> json) => PartDbInfo(
        version: json['version'] as String? ?? '?',
        title: json['title'] as String? ?? 'Part-DB',
        gitCommit: json['git_commit'] as String?,
        defaultUri: json['default_uri'] as String?,
        baseCurrency: json['base_currency'] as String?,
      );

  final String version;
  final String title;
  final String? gitCommit;
  final String? defaultUri;

  /// ISO-Code der Basiswährung (Preise ohne eigene Währung).
  final String? baseCurrency;
}

/// Antwort von `GET /api/tokens/current` (nur für API-Tokens, nicht OAuth).
class ApiTokenInfo {
  const ApiTokenInfo({
    required this.name,
    required this.level,
    this.userId,
    this.userName,
    this.validUntil,
  });

  factory ApiTokenInfo.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    return ApiTokenInfo(
      name: json['name'] as String? ?? '',
      level: json['level'] as int? ?? 1,
      userId: user is Map ? user['id'] as int? : null,
      userName: user is Map ? user['name'] as String? : null,
      validUntil: DateTime.tryParse(json['valid_until'] as String? ?? ''),
    );
  }

  final String name;

  /// 1 = read_only, 2 = edit, 3 = admin, 4 = full (Part-DB `ApiTokenLevel`).
  final int level;
  final int? userId;
  final String? userName;
  final DateTime? validUntil;
}
