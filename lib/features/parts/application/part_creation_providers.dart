import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/ui/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../data/part_creation_repository.dart';

/// Neue Bestände anlegen und Fotos hochladen.
final partCreationRepositoryProvider = Provider<PartCreationRepository>((ref) {
  final api = ref.watch(partDbApiProvider);
  if (api == null) throw StateError('not logged in');
  return PartCreationRepository(api);
});

String creationErrorText(AppLocalizations l, Object e) => switch (e) {
  ForbiddenFailure() => l.errorCreateForbidden,
  NoPhotoAttachmentTypeFailure() => l.errorNoPhotoType,
  _ => failureMessage(l, e),
};
