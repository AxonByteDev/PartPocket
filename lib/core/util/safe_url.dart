/// Nur `http`/`https`-Adressen mit Host zulassen.
///
/// URLs aus Part-DB (Lieferanten-Links, Datenblätter, Kommentare …) sind
/// Daten, die jeder mit Schreibrechten setzen kann. Andere Schemata wie
/// `tel:`, `sms:`, `intent:`, `file:` oder Deep-Links fremder Apps werden
/// deshalb weder geöffnet noch geladen.
Uri? safeWebUri(Uri? uri) {
  if (uri == null) return null;
  final scheme = uri.scheme.toLowerCase();
  if ((scheme != 'https' && scheme != 'http') || uri.host.isEmpty) {
    return null;
  }
  return uri;
}

Uri? parseSafeWebUri(String? url) =>
    url == null ? null : safeWebUri(Uri.tryParse(url.trim()));
