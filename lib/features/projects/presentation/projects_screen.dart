import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/models/project.dart';
import '../../../core/ui/failure_messages.dart';
import '../../../core/ui/image_viewer.dart';
import '../../../l10n/app_localizations.dart';
import '../application/projects_providers.dart';

String projectStatusLabel(AppLocalizations l, ProjectStatus s) => switch (s) {
  ProjectStatus.draft => l.projectStatusDraft,
  ProjectStatus.planning => l.projectStatusPlanning,
  ProjectStatus.inProduction => l.projectStatusInProduction,
  ProjectStatus.finished => l.projectStatusFinished,
  ProjectStatus.archived => l.projectStatusArchived,
};

class ProjectsScreen extends ConsumerWidget {
  const ProjectsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(projectsProvider);

    return Scaffold(
      appBar: AppBar(title: Text(l.navProjects)),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(projectsProvider.future),
        child: async.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ErrorBanner(e),
              TextButton(
                onPressed: () => ref.invalidate(projectsProvider),
                child: Text(l.retry),
              ),
            ],
          ),
          data: (projects) => projects.isEmpty
              ? ListView(
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(32),
                      child: Text(l.projectsEmpty, textAlign: TextAlign.center),
                    ),
                  ],
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  itemCount: projects.length,
                  separatorBuilder: (_, _) => const Divider(height: 1),
                  itemBuilder: (context, i) {
                    final p = projects[i];
                    return ListTile(
                      leading: AttachmentThumbnail(
                        attachment: p.picture,
                        icon: Icons.developer_board,
                      ),
                      title: Text(p.name),
                      subtitle: p.status == null && p.description.isEmpty
                          ? null
                          : Text(
                              [
                                if (p.status != null)
                                  projectStatusLabel(l, p.status!),
                                if (p.description.isNotEmpty) p.description,
                              ].join(' · '),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                      onTap: () => context.go('/projects/${p.id}'),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
