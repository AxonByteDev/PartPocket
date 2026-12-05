import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/api/models/part.dart';
import '../../../core/api/models/project.dart';
import '../../../core/ui/failure_messages.dart';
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

/// Vorschaubild eines Anhangs (z. B. Projektbild) mit Platzhalter.
class AttachmentThumbnail extends ConsumerWidget {
  const AttachmentThumbnail({
    super.key,
    required this.attachment,
    this.size = 48,
    this.icon = Icons.image_outlined,
    this.useFullImage = false,
  });

  final Attachment? attachment;
  final double size;
  final IconData icon;
  final bool useFullImage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final api = ref.watch(partDbApiProvider);
    final a = attachment;
    final scheme = Theme.of(context).colorScheme;
    final url = api?.resolveMediaUrl(
      useFullImage
          ? (a?.mediaUrl ?? a?.thumbnailUrl)
          : (a?.thumbnailUrl ?? a?.mediaUrl),
    );
    final placeholder = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: scheme.onSurfaceVariant, size: size * 0.5),
    );
    if (url == null) return placeholder;
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: Container(
        color: Colors.white,
        width: size,
        height: size,
        child: Image.network(
          url.toString(),
          fit: BoxFit.contain,
          errorBuilder: (_, _, _) => placeholder,
          loadingBuilder: (context, child, progress) =>
              progress == null ? child : placeholder,
        ),
      ),
    );
  }
}
