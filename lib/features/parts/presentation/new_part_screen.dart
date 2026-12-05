import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/api/api_providers.dart';
import '../../../core/api/models/part.dart';
import '../../../core/ui/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../application/parts_providers.dart';
import '../data/part_creation_repository.dart';
import 'entity_picker_sheet.dart';
import 'photo_picker.dart';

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

/// Neues Bauteil mit Foto, Kategorie und optionalem Anfangsbestand.
class NewPartScreen extends ConsumerStatefulWidget {
  const NewPartScreen({super.key});

  @override
  ConsumerState<NewPartScreen> createState() => _NewPartScreenState();
}

class _NewPartScreenState extends ConsumerState<NewPartScreen> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _mpn = TextEditingController();
  final _amount = TextEditingController();
  final _minAmount = TextEditingController();
  EntityRef? _category;
  EntityRef? _location;
  PhotoData? _photo;
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_name, _description, _mpn, _amount, _minAmount]) {
      c.dispose();
    }
    super.dispose();
  }

  double? _num(TextEditingController c) =>
      double.tryParse(c.text.trim().replaceAll(',', '.'));

  Future<void> _pick({required bool category}) async {
    final l = AppLocalizations.of(context);
    final pick = await showEntityPicker(
      context,
      title: category ? l.newPartCategory : l.filterLocation,
      provider: category ? categoriesProvider : storageLocationsProvider,
      selected: category ? _category : _location,
    );
    if (pick == null || !mounted) return;
    setState(() {
      if (category) {
        _category = pick.entity;
      } else {
        _location = pick.entity;
      }
      _error = null;
    });
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    if (_name.text.trim().isEmpty) {
      setState(() => _error = l.errorNameRequired);
      return;
    }
    if (_category == null) {
      setState(() => _error = l.errorCategoryRequired);
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await ref
          .read(partCreationRepositoryProvider)
          .createPart(
            NewPartDraft(
              name: _name.text,
              category: _category!,
              description: _description.text,
              manufacturerProductNumber: _mpn.text,
              minAmount: _num(_minAmount),
              storageLocation: _location,
              amount: _num(_amount) ?? 0,
              photo: _photo,
            ),
          );
      if (!mounted) return;
      final problems = [
        if (result.lotError != null) l.newPartLotFailed,
        if (result.photoError is NoPhotoAttachmentTypeFailure)
          l.errorNoPhotoType
        else if (result.photoError != null)
          l.photoUploadFailed,
      ];
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            problems.isEmpty
                ? l.newPartCreated
                : l.newPartPartial(problems.join('; ')),
          ),
        ),
      );
      ref.read(partSearchProvider.notifier).refresh();
      context.pushReplacement('/parts/${result.part.id}');
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = creationErrorText(l, e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l.newPart)),
      body: AbsorbPointer(
        absorbing: _busy,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _PhotoBox(
              photo: _photo,
              onPick: () async {
                final p = await pickPhoto(context);
                if (p != null && mounted) setState(() => _photo = p);
              },
              onRemove: () => setState(() => _photo = null),
            ),
            const SizedBox(height: 16),
            TextField(
              key: const Key('newPart.name'),
              controller: _name,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l.newPartName),
              onChanged: (_) => setState(() => _error = null),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _description,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(labelText: l.newPartDescription),
              maxLines: null,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('newPart.category'),
              onPressed: () => _pick(category: true),
              icon: const Icon(Icons.category_outlined),
              label: Align(
                alignment: Alignment.centerLeft,
                child: Text(_category?.fullPath ?? l.newPartChooseCategory),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _mpn,
              autocorrect: false,
              decoration: InputDecoration(labelText: l.newPartMpn),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              key: const Key('newPart.location'),
              onPressed: () => _pick(category: false),
              icon: const Icon(Icons.place_outlined),
              label: Align(
                alignment: Alignment.centerLeft,
                child: Text(_location?.fullPath ?? l.newPartChooseLocation),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('newPart.amount'),
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    decoration: InputDecoration(labelText: l.newPartAmount),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: _minAmount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    decoration: InputDecoration(labelText: l.newPartMinAmount),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
            ],
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const Key('newPart.save'),
              onPressed: _busy ? null : _save,
              icon: _busy
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.check),
              label: Text(l.newPartSave),
            ),
          ],
        ),
      ),
    );
  }
}

class _PhotoBox extends StatelessWidget {
  const _PhotoBox({
    required this.photo,
    required this.onPick,
    required this.onRemove,
  });

  final PhotoData? photo;
  final VoidCallback onPick;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final p = photo;
    return Column(
      children: [
        InkWell(
          onTap: onPick,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            height: 180,
            width: double.infinity,
            decoration: BoxDecoration(
              color: scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(12),
            ),
            clipBehavior: Clip.antiAlias,
            child: p == null
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.add_a_photo_outlined,
                        size: 40,
                        color: scheme.onSurfaceVariant,
                      ),
                      const SizedBox(height: 8),
                      Text(l.photoAdd),
                    ],
                  )
                : Image.memory(
                    Uint8List.fromList(p.bytes),
                    fit: BoxFit.contain,
                  ),
          ),
        ),
        if (p != null)
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: onRemove,
                icon: const Icon(Icons.delete_outline),
                label: Text(l.photoRemove),
              ),
              TextButton.icon(
                onPressed: onPick,
                icon: const Icon(Icons.photo_camera_outlined),
                label: Text(l.photoChange),
              ),
            ],
          ),
      ],
    );
  }
}
