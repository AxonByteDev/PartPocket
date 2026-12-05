import 'dart:math' as math;

import '../../../core/api/models/part.dart';
import '../../../core/api/models/project.dart';
import '../../../core/api/partdb_api.dart';

/// Eine BOM-Position mit dem vollständig geladenen Bauteil (für Bestand und
/// Lagerorte).
class BomLine {
  const BomLine(this.entry, this.part);

  final BomEntry entry;

  /// `null`, wenn die Position kein Bauteil hat oder es nicht ladbar war.
  final Part? part;

  double needed(int buildCount) => entry.quantity * buildCount;

  /// Bekannter Gesamtbestand (Bestände mit unbekannter Menge zählen nicht).
  double get available => part?.totalInstock ?? 0;

  bool enoughFor(int buildCount) =>
      part != null && available + 1e-9 >= needed(buildCount);

  /// Bestände mit Menge > 0, nach Lagerort sortiert.
  List<PartLot> get stockedLots {
    final lots = (part?.lots ?? const <PartLot>[])
        .where((l) => l.amount > 0 && !l.instockUnknown)
        .toList();
    lots.sort(
      (a, b) => (a.storageLocation?.fullPath ?? '￿').toLowerCase().compareTo(
        (b.storageLocation?.fullPath ?? '￿').toLowerCase(),
      ),
    );
    return lots;
  }

  /// Lagerort, an dem man zuerst sucht (für die Sortierung der Pickliste).
  String? get primaryLocation =>
      stockedLots.firstOrNull?.storageLocation?.fullPath;

  BomLine withPart(Part p) => BomLine(entry, p);
}

/// Pickliste: nach Lagerort sortiert, damit man einmal durchs Lager läuft.
/// Positionen ohne Bestand bzw. ohne Bauteil stehen am Ende.
List<BomLine> sortForPicking(Iterable<BomLine> lines) =>
    lines.toList()..sort((a, b) {
      final la = a.primaryLocation?.toLowerCase();
      final lb = b.primaryLocation?.toLowerCase();
      // Ohne Bestand: erst Positionen mit Bauteil, dann die ohne.
      if (la == null && lb == null && (a.part == null) != (b.part == null)) {
        return a.part == null ? 1 : -1;
      }
      if (la == null && lb != null) return 1;
      if (la != null && lb == null) return -1;
      if (la != null && lb != null) {
        final c = la.compareTo(lb);
        if (c != 0) return c;
      }
      return a.entry.label.toLowerCase().compareTo(b.entry.label.toLowerCase());
    });

class ProjectsRepository {
  ProjectsRepository(this.api, {this.concurrency = 4});

  final PartDbApi api;
  final int concurrency;

  Future<List<Project>> projects() => api.getAllProjects();

  /// Projekt, Stückliste und alle verknüpften Bauteile (parallel, begrenzt).
  Future<(Project, List<BomLine>)> loadBuild(int projectId) async {
    final (project, bom) = await (
      api.getProject(projectId),
      api.getProjectBom(projectId),
    ).wait;
    final ids = {for (final e in bom) ?e.part?.id}.toList();
    final parts = await _loadParts(ids);
    return (project, [for (final e in bom) BomLine(e, parts[e.part?.id])]);
  }

  Future<Part> loadPart(int id) => api.getPart(id);

  Future<Map<int, Part>> _loadParts(List<int> ids) async {
    final result = <int, Part>{};
    var next = 0;
    Future<void> worker() async {
      while (next < ids.length) {
        final id = ids[next++];
        result[id] = await api.getPart(id);
      }
    }

    await Future.wait(
      List.generate(math.min(concurrency, ids.length), (_) => worker()),
    );
    return result;
  }
}
