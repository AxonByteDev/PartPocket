/// Datenquellen („Info-Provider“) von Part-DB, z. B. DigiKey, Mouser, LCSC.
///
/// Die Anbieter fragt ausschließlich der Part-DB-Server ab; die App spricht
/// nur mit dem eigenen Server.
library;

/// Eintrag aus `GET /api/info_providers` (nur aktive Anbieter).
class InfoProvider {
  const InfoProvider({required this.key, required this.name});

  static InfoProvider? fromJson(Object? json) {
    if (json is! Map) return null;
    final key = json['key'];
    if (key is! String || key.isEmpty) return null;
    final name = json['name'];
    return InfoProvider(key: key, name: name is String ? name : key);
  }

  final String key;
  final String name;
}

/// Treffer aus `POST /api/info_providers/search` (`SearchResultDTO`).
class ProviderSearchResult {
  const ProviderSearchResult({
    required this.providerKey,
    required this.providerId,
    required this.name,
    this.description = '',
    this.category,
    this.manufacturer,
    this.mpn,
    this.footprint,
  });

  static ProviderSearchResult? fromJson(Object? json) {
    if (json is! Map) return null;
    String? str(String k) {
      final v = json[k];
      return v is String && v.trim().isNotEmpty ? v.trim() : null;
    }

    final key = str('provider_key');
    final id = str('provider_id');
    if (key == null || id == null) return null;
    return ProviderSearchResult(
      providerKey: key,
      providerId: id,
      name: str('name') ?? id,
      description: str('description') ?? '',
      category: str('category'),
      manufacturer: str('manufacturer'),
      mpn: str('mpn'),
      footprint: str('footprint'),
    );
  }

  final String providerKey;
  final String providerId;
  final String name;
  final String description;

  /// Kategorie laut Anbieter (Text, nicht die Part-DB-Kategorie).
  final String? category;
  final String? manufacturer;

  /// Herstellernummer.
  final String? mpn;
  final String? footprint;
}
