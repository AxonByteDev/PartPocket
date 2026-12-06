/// Projekte und Stücklisten (BOM) – geprüft gegen Part-DB 2.15.
library;

import 'part.dart';

enum ProjectStatus {
  draft('draft'),
  planning('planning'),
  inProduction('in_production'),
  finished('finished'),
  archived('archived');

  const ProjectStatus(this.apiValue);
  final String apiValue;

  static ProjectStatus? fromApi(Object? v) {
    for (final s in values) {
      if (s.apiValue == v) return s;
    }
    return null;
  }
}

String _str(Object? v) => v is String ? v : '';

class Project {
  const Project({
    required this.id,
    required this.name,
    this.description = '',
    this.comment = '',
    this.status,
    this.picture,
    this.attachments = const [],
  });

  static Project? fromJson(Object? json) {
    if (json is! Map) return null;
    final m = json.cast<String, dynamic>();
    final id = m['id'];
    if (id is! int) return null;
    return Project(
      id: id,
      name: _str(m['name']),
      description: _str(m['description']),
      comment: _str(m['comment']),
      status: ProjectStatus.fromApi(m['status']),
      picture: Attachment.fromJson(m['master_picture_attachment']),
      attachments: [
        if (m['attachments'] case final List list)
          for (final a in list) ?Attachment.fromJson(a),
      ],
    );
  }

  final int id;
  final String name;
  final String description;
  final String comment;

  /// Nicht gesetzt = kein Status (das Feld fehlt dann in der Antwort).
  final ProjectStatus? status;
  final Attachment? picture;

  /// Dem Projekt hinterlegte Dateien (Schaltplan, Anleitung, Gerber …).
  final List<Attachment> attachments;
}

/// Eine Position der Stückliste.
class BomEntry {
  const BomEntry({
    required this.id,
    required this.quantity,
    this.mountnames = '',
    this.name = '',
    this.comment = '',
    this.part,
  });

  static BomEntry? fromJson(Object? json) {
    if (json is! Map) return null;
    final m = json.cast<String, dynamic>();
    final id = m['id'];
    if (id is! int) return null;
    final q = m['quantity'];
    return BomEntry(
      id: id,
      quantity: q is num ? q.toDouble() : double.tryParse(_str(q)) ?? 1,
      mountnames: _str(m['mountnames']).trim(),
      name: _str(m['name']).trim(),
      comment: _str(m['comment']).trim(),
      part: EntityRef.fromJson(m['part']),
    );
  }

  final int id;
  final double quantity;

  /// Bestückungsnamen, z. B. "R1, R2".
  final String mountnames;

  /// Freitext-Name; bei Positionen ohne verknüpftes Bauteil der einzige Name.
  final String name;
  final String comment;

  /// `null` = Position ohne Bauteil in Part-DB (nur Name).
  final EntityRef? part;

  /// Bezeichnung für die Liste: Bestückungsnamen, sonst Name.
  String get label => mountnames.isNotEmpty ? mountnames : name;
}
