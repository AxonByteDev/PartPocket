import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/api/models/part.dart';
import '../../../core/api/models/project.dart';
import '../../parts/application/parts_providers.dart';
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
    this.withdrawn = const {},
  });

  final Project project;
  final List<BomLine> lines;
  final int buildCount;

  /// IDs der abgehakten BOM-Positionen (nur lokal, nicht in Part-DB).
  final Set<int> picked;

  /// IDs der Positionen, die in dieser Sitzung in Part-DB ausgebucht wurden.
  final Set<int> withdrawn;

  /// Abgehakt, aber noch nicht ausgebucht (nur Positionen mit Bauteil).
  List<BomLine> get pendingBookOut => sortedLines
      .where(
        (l) =>
            l.part != null &&
            picked.contains(l.entry.id) &&
            !withdrawn.contains(l.entry.id),
      )
      .toList();

  List<BomLine> get sortedLines => sortForPicking(lines);
  int get missingCount =>
      lines.where((l) => l.part != null && !l.enoughFor(buildCount)).length;

  ProjectBuild copyWith({
    List<BomLine>? lines,
    int? buildCount,
    Set<int>? picked,
    Set<int>? withdrawn,
  }) => ProjectBuild(
    project: project,
    lines: lines ?? this.lines,
    buildCount: buildCount ?? this.buildCount,
    picked: picked ?? this.picked,
    withdrawn: withdrawn ?? this.withdrawn,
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
        withdrawn: old?.withdrawn ?? const {},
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
    if (s != null) {
      state = AsyncData(s.copyWith(picked: const {}, withdrawn: const {}));
    }
  }

  /// Nach einer Entnahme: Bauteil neu laden (alle Positionen mit diesem
  /// Bauteil) und die Position abhaken.
  Future<void> afterWithdraw(BomEntry entry) async {
    final s0 = state.value;
    if (s0 != null) {
      state = AsyncData(
        s0.copyWith(
          picked: {...s0.picked, entry.id},
          withdrawn: {...s0.withdrawn, entry.id},
        ),
      );
    }
    final partId = entry.part?.id;
    if (partId != null) await _refreshParts({partId});
  }

  /// Alle [plans] mit genug Bestand in Part-DB ausbuchen (Bestand für
  /// Bestand). [onProgress] meldet erledigte Positionen.
  Future<BookOutResult> bookOut(
    List<BookOutPlan> plans, {
    required String comment,
    void Function(int done, int total)? onProgress,
  }) async {
    final todo = plans.where((p) => p.possible).toList();
    final stock = ref.read(partsRepositoryProvider);
    final done = <int>{};
    final failed = <(BookOutPlan, Object)>[];
    for (final (i, plan) in todo.indexed) {
      onProgress?.call(i, todo.length);
      try {
        for (final a in plan.allocations) {
          await stock.changeStock(
            lotId: a.lot.id,
            delta: -a.amount,
            integerOnly: plan.line.part!.usesIntegerAmounts,
            comment: comment,
          );
        }
        done.add(plan.line.entry.id);
      } on Object catch (e) {
        failed.add((plan, e));
      }
    }
    onProgress?.call(todo.length, todo.length);

    final s = state.value;
    if (s != null) {
      state = AsyncData(
        s.copyWith(
          picked: {...s.picked, ...done},
          withdrawn: {...s.withdrawn, ...done},
        ),
      );
    }
    await _refreshParts({for (final p in todo) ?p.line.part?.id});
    return BookOutResult(done.length, failed);
  }

  /// Bauteile neu laden (Bestand/Lagerorte aktuell halten).
  Future<void> _refreshParts(Set<int> partIds) async {
    final fresh = <int, Part>{};
    for (final id in partIds) {
      try {
        fresh[id] = await _repo.loadPart(id);
      } on Object {
        // Anzeige bleibt beim alten Stand.
      }
    }
    final s = state.value;
    if (s == null || fresh.isEmpty) return;
    state = AsyncData(
      s.copyWith(
        lines: [
          for (final l in s.lines)
            fresh[l.entry.part?.id] != null
                ? l.withPart(fresh[l.entry.part!.id]!)
                : l,
        ],
      ),
    );
    for (final p in fresh.values) {
      ref.read(partSearchProvider.notifier).updatePart(p);
    }
  }
}

class BookOutResult {
  const BookOutResult(this.doneCount, this.failed);
  final int doneCount;
  final List<(BookOutPlan, Object)> failed;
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
