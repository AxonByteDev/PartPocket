import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/auth/session_controller.dart';
import '../../parts/application/parts_providers.dart';

/// Version geändert: von [from] auf [to].
typedef ServerUpdate = ({String from, String to});

/// Fragt `/api/info` neu ab und übernimmt Version/Titel ins Profil.
/// Liefert die Änderung, wenn Part-DB inzwischen aktualisiert wurde.
/// Fehler (z. B. offline) werden ignoriert.
Future<ServerUpdate?> refreshServerInfo(WidgetRef ref) async {
  if (ref.read(isDemoProvider)) return null;
  try {
    final info = await ref.refresh(partDbInfoProvider.future);
    final from = await ref
        .read(sessionControllerProvider.notifier)
        .applyServerInfo(info);
    return from == null ? null : (from: from, to: info.version);
  } on Object {
    return null;
  }
}
