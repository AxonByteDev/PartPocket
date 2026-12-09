import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/ui/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/auth/session_controller.dart';
import '../../../core/util/version.dart';
import '../data/part_creation_repository.dart';
import '../data/provider_import_repository.dart';

/// Neue Bestände anlegen und Fotos hochladen.
final partCreationRepositoryProvider = Provider<PartCreationRepository>((ref) {
  final api = ref.watch(partDbApiProvider);
  if (api == null) throw StateError('not logged in');
  return PartCreationRepository(api);
});

final providerImportRepositoryProvider = Provider<ProviderImportRepository>((
  ref,
) {
  final api = ref.watch(partDbApiProvider);
  if (api == null) throw StateError('not logged in');
  return ProviderImportRepository(api);
});

/// Kann der Server Bauteile aus Anbieterdaten anlegen (Part-DB ≥ 2.21.0)?
/// Die Demo kann es mit Beispiel-Anbietern.
final canCreateFromProviderProvider = Provider<bool>((ref) {
  final version = ref.watch(
    sessionControllerProvider.select(
      (s) => s.value?.session?.profile.serverVersion,
    ),
  );
  return versionAtLeast(version, minVersionCreateFromProvider);
});

String creationErrorText(AppLocalizations l, Object e) => switch (e) {
  ForbiddenFailure() => l.errorCreateForbidden,
  NoPhotoAttachmentTypeFailure() => l.errorNoPhotoType,
  _ => failureMessage(l, e),
};
