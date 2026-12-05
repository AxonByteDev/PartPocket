import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/api/models/part.dart';
import '../../../core/api/models/project.dart';
import '../data/projects_repository.dart';

final projectsRepositoryProvider = Provider<ProjectsRepository>((ref) {
  final api = ref.watch(partDbApiProvider);
  if (api == null) throw StateError('not logged in');
  return ProjectsRepository(api);
});

final projectsProvider = FutureProvider.autoDispose<List<Project>>(
  (ref) => ref.watch(projectsRepositoryProvider).projects(),
);

class ProjectBuild {
  const ProjectBuild({
    required this.project,
    required this.lines,
    this.buildCount = 1,
    this.picked = const {},
  });

  final Project project;
  final List<BomLine> lines;
  final int buildCount;

  /// IDs der abgehakten BOM-Positionen (nur lokal, nicht in Part-DB).
  final Set<int> picked;

  List<BomLine> get sortedLines => sortForPicking(lines);
  int get missingCount =>
      lines.where((l) => l.part != null && !l.enoughFor(buildCount)).length;

  ProjectBuild copyWith({
    List<BomLine>? lines,
    int? buildCount,
    Set<int>? picked,
  }) => ProjectBuild(
    project: project,
    lines: lines ?? this.lines,
    buildCount: buildCount ?? this.buildCount,
    picked: picked ?? this.picked,
  );
}

/// Zustand "Projekt bauen". Bleibt während der Sitzung erhalten, damit
/// Häkchen und Anzahl nicht verloren gehen, wenn man zwischendurch ein
/// Bauteil öffnet.
class ProjectBuildController extends AsyncNotifier<ProjectBuild> {
  ProjectBuildController(this.projectId);
  final int projectId;

  ProjectsRepository get _repo => ref.read(projectsRepositoryProvider);

  @override
  Future<ProjectBuild> build() async {
    final (project, lines) = await ref
        .watch(projectsRepositoryProvider)
        .loadBuild(projectId);
    return ProjectBuild(project: project, lines: lines);
  }

  /// Neu laden, Anzahl und Häkchen behalten.
  Future<void> reload() async {
    final old = state.value;
    final (project, lines) = await _repo.loadBuild(projectId);
    state = AsyncData(
      ProjectBuild(
        project: project,
        lines: lines,
        buildCount: old?.buildCount ?? 1,
        picked: old?.picked ?? const {},
      ),
    );
  }

  void setBuildCount(int count) {
    final s = state.value;
    if (s == null || count < 1) return;
    state = AsyncData(s.copyWith(buildCount: count));
  }

  void setPicked(int entryId, bool picked) {
    final s = state.value;
    if (s == null) return;
    state = AsyncData(
      s.copyWith(
        picked: picked
            ? {...s.picked, entryId}
            : ({...s.picked}..remove(entryId)),
      ),
    );
  }

  void resetPicked() {
    final s = state.value;
    if (s != null) state = AsyncData(s.copyWith(picked: const {}));
  }

  /// Nach einer Entnahme: Bauteil neu laden (alle Positionen mit diesem
  /// Bauteil) und die Position abhaken.
  Future<void> afterWithdraw(BomEntry entry) async {
    setPicked(entry.id, true);
    final partId = entry.part?.id;
    if (partId == null) return;
    final Part fresh;
    try {
      fresh = await _repo.loadPart(partId);
    } on Object {
      return; // Anzeige bleibt beim alten Stand; Entnahme war erfolgreich.
    }
    final s = state.value;
    if (s == null) return;
    state = AsyncData(
      s.copyWith(
        lines: [
          for (final l in s.lines)
            l.entry.part?.id == partId ? l.withPart(fresh) : l,
        ],
      ),
    );
  }
}

final projectBuildProvider =
    AsyncNotifierProvider.family<ProjectBuildController, ProjectBuild, int>(
      ProjectBuildController.new,
    );

/// Fehlteile als Text (Menge, die zusätzlich gekauft werden muss).
String missingPartsText(
  ProjectBuild b, {
  required String title,
  required String Function(BomLine line, double amount) amount,
}) {
  final buf = StringBuffer(title);
  for (final line in b.sortedLines) {
    if (line.part == null || line.enoughFor(b.buildCount)) continue;
    final short = line.needed(b.buildCount) - line.available;
    buf.write('\n- ${line.part!.name}: ${amount(line, short)}');
    if (line.entry.label.isNotEmpty) buf.write(' (${line.entry.label})');
  }
  return buf.toString();
}
