import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

/// Gespeicherte Antwort für den Offline-Betrieb.
class CachedResponse {
  const CachedResponse(this.data, this.savedAt);
  final Object data;
  final DateTime savedAt;
}

/// Zwischenspeicher für GET-Antworten je Server. Wird nur genutzt, wenn
/// der Server nicht erreichbar ist (keine Beschleunigung, kein Ersatz für
/// aktuelle Daten).
abstract interface class ApiCache {
  Future<CachedResponse?> read(String key);
  Future<void> write(String key, Object data);
  Future<void> clear();
}

class MemoryApiCache implements ApiCache {
  final Map<String, CachedResponse> entries = {};
  DateTime Function() now = DateTime.now;

  @override
  Future<CachedResponse?> read(String key) async => entries[key];

  @override
  Future<void> write(String key, Object data) async =>
      entries[key] = CachedResponse(data, now());

  @override
  Future<void> clear() async => entries.clear();
}

/// Ein JSON-Datei je Anfrage im App-Support-Verzeichnis (nicht im
/// Backup, wird vom System nicht gelöscht).
class FileApiCache implements ApiCache {
  FileApiCache(this._dirFactory);

  /// Lazy, damit ein fehlendes Plugin (z. B. in Tests) erst beim Zugriff
  /// auffällt und dort abgefangen wird.
  final Future<Directory> Function() _dirFactory;
  Future<Directory> get _dir => _dirFactory();

  Future<File> _file(String key) async =>
      File('${(await _dir).path}/${sha1.convert(utf8.encode(key))}.json');

  @override
  Future<CachedResponse?> read(String key) async {
    try {
      final f = await _file(key);
      if (!await f.exists()) return null;
      final m = jsonDecode(await f.readAsString()) as Map<String, dynamic>;
      return CachedResponse(
        m['data'] as Object,
        DateTime.parse(m['saved_at'] as String),
      );
    } on Object {
      return null; // defekter Eintrag = kein Eintrag
    }
  }

  @override
  Future<void> write(String key, Object data) async {
    try {
      final f = await _file(key);
      await f.parent.create(recursive: true);
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(
        jsonEncode({
          'saved_at': DateTime.now().toUtc().toIso8601String(),
          'data': data,
        }),
      );
      await tmp.rename(f.path);
    } on Object {
      // Cache ist optional – Fehler beim Schreiben ignorieren.
    }
  }

  @override
  Future<void> clear() async {
    try {
      final d = await _dir;
      if (await d.exists()) await d.delete(recursive: true);
    } on Object {
      // ignorieren
    }
  }
}

/// Eindeutiger Schlüssel aus Pfad und (sortierten) Query-Parametern.
String cacheKey(String path, Map<String, dynamic>? query) {
  if (query == null || query.isEmpty) return path;
  final keys = query.keys.toList()..sort();
  return '$path?${keys.map((k) => '$k=${query[k]}').join('&')}';
}
