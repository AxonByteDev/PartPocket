import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/models/part.dart';
import '../../../l10n/app_localizations.dart';
import '../application/parts_providers.dart';
import 'entity_picker_sheet.dart';
import '../application/part_creation_providers.dart';

/// Neuen Bestand für ein vorhandenes Bauteil anlegen.
Future<PartLot?> showNewLotSheet(BuildContext context, {required Part part}) =>
    showModalBottomSheet<PartLot>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _NewLotSheet(part: part),
    );

class _NewLotSheet extends ConsumerStatefulWidget {
  const _NewLotSheet({required this.part});
  final Part part;

  @override
  ConsumerState<_NewLotSheet> createState() => _NewLotSheetState();
}

class _NewLotSheetState extends ConsumerState<_NewLotSheet> {
  final _amount = TextEditingController();
  final _description = TextEditingController();
  EntityRef? _location;
  bool _busy = false;
  String? _error;

  bool get _integer => widget.part.usesIntegerAmounts;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final l = AppLocalizations.of(context);
    final amount =
        double.tryParse(_amount.text.trim().replaceAll(',', '.')) ?? 0;
    if (amount < 0 || (_integer && amount != amount.roundToDouble())) {
      setState(
        () => _error = _integer
            ? l.errorStockInvalidInteger
            : l.errorStockInvalid,
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final lot = await ref
          .read(partCreationRepositoryProvider)
          .createLot(
            partId: widget.part.id,
            location: _location,
            amount: amount,
            description: _description.text.trim(),
          );
      if (mounted) Navigator.pop(context, lot);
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
    return Padding(
      padding: EdgeInsets.fromLTRB(
        24,
        0,
        24,
        24 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(l.newLot, style: theme.textTheme.titleLarge),
          Text(widget.part.name, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const Key('newLot.location'),
            onPressed: _busy
                ? null
                : () async {
                    final pick = await showEntityPicker(
                      context,
                      title: l.filterLocation,
                      provider: storageLocationsProvider,
                      selected: _location,
                    );
                    if (pick != null && mounted) {
                      setState(() => _location = pick.entity);
                    }
                  },
            icon: const Icon(Icons.place_outlined),
            label: Align(
              alignment: Alignment.centerLeft,
              child: Text(_location?.fullPath ?? l.chooseLocation),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('newLot.amount'),
            controller: _amount,
            enabled: !_busy,
            keyboardType: TextInputType.numberWithOptions(decimal: !_integer),
            inputFormatters: [
              FilteringTextInputFormatter.allow(
                _integer ? RegExp(r'[0-9]') : RegExp(r'[0-9.,]'),
              ),
            ],
            decoration: InputDecoration(
              labelText: l.amountLabel,
              suffixText: widget.part.unit?.unit,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _description,
            enabled: !_busy,
            decoration: InputDecoration(labelText: l.newLotDescription),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: TextStyle(color: theme.colorScheme.error)),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('newLot.save'),
            onPressed: _busy ? null : _save,
            icon: _busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.add_box_outlined),
            label: Text(l.newLotSave),
          ),
        ],
      ),
    );
  }
}
