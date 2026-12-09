/// `true`, wenn [version] (z. B. „2.21.3“ oder „2.21.0-dev“) mindestens
/// [minimum] ist. Unbekannte oder unlesbare Versionen gelten als zu alt.
bool versionAtLeast(String? version, String minimum) {
  final v = _parts(version);
  final m = _parts(minimum);
  if (v == null || m == null) return false;
  for (var i = 0; i < 3; i++) {
    if (v[i] != m[i]) return v[i] > m[i];
  }
  return true;
}

List<int>? _parts(String? version) {
  final match = RegExp(
    r'^v?(\d+)(?:\.(\d+))?(?:\.(\d+))?',
  ).firstMatch(version?.trim() ?? '');
  if (match == null) return null;
  return [for (var i = 1; i <= 3; i++) int.tryParse(match.group(i) ?? '') ?? 0];
}
