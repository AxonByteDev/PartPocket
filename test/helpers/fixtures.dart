import 'dart:convert';
import 'dart:io';

/// Lädt eine (anonymisierte) echte API-Antwort aus test/fixtures.
dynamic fixture(String name) =>
    jsonDecode(File('test/fixtures/$name').readAsStringSync());
