import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/api/models/part.dart';
import '../../../core/ui/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../application/parts_providers.dart';
import '../data/parts_repository.dart';
import 'entity_picker_sheet.dart';
import 'part_widgets.dart';

/// Bestand an einen anderen Lagerort umlagern. Gibt den Ziel-Lagerort
/// zurück, `null` bei Abbruch.
Future<EntityRef?> showMoveStockSheet(
  BuildContext context, {
  required Part part,
  required PartLot lot,
}) => showModalBottomSheet<EntityRef>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _MoveStockSheet(part: part, lot: lot),
);

class _MoveStockSheet extends ConsumerStatefulWidget {
  const _MoveStockSheet({required this.part, required this.lot});
  final Part part;
  final PartLot lot;

  @override
  ConsumerState<_MoveStockSheet> createState() => _MoveStockSheetState();
}

class _MoveStockSheetState extends ConsumerState<_MoveStockSheet> {
  late final _amount = TextEditingController(text: _fmt(widget.lot.amount));
  final _comment = TextEditingController();
  EntityRef? _target;
  bool _busy = false;
  Object? _error;

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toString();

  bool get _integer => widget.part.usesIntegerAmounts;

  @override
  void dispose() {
    _amount.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _pickTarget() async {
    final l = AppLocalizations.of(context);
    final pick = await showEntityPicker(
      context,
      title: l.moveTarget,
      provider: storageLocationsProvider,
      selected: _target,
    );
    if (pick != null && mounted) {
      setState(() {
        _target = pick.entity;
        _error = null;
      });
    }
  }

  Future<void> _submit() async {
    final l = AppLocalizations.of(context);
    final target = _target;
    if (target == null) {
      setState(() => _error = l.errorMoveNoTarget);
      return;
    }
    final amount = double.tryParse(_amount.text.trim().replaceAll(',', '.'));
    if (amount == null) {
      setState(
        () =>
            _error = const StockChangeException(StockChangeError.invalidAmount),
      );
      return;
    }
    final from = widget.lot.storageLocation?.fullPath ?? l.noStorageLocation;
    final comment = _comment.text.trim().isEmpty
        ? l.moveComment(from, target.fullPath)
        : _comment.text.trim();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(partsRepositoryProvider)
          .moveStock(
            partId: widget.part.id,
            fromLotId: widget.lot.id,
            target: target,
            amount: amount,
            integerOnly: _integer,
            comment: comment,
          );
      if (mounted) Navigator.pop(context, target);
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = e;
        });
      }
    }
  }

  String _errorText(AppLocalizations l, Object e) => switch (e) {
    String s => s,
    StockChangeException(error: StockChangeError.sameLocation) =>
      l.errorMoveSameLocation,
    StockChangeException(error: StockChangeError.amountUnknown) =>
      l.errorStockUnknown,
    StockChangeException(
      error: StockChangeError.insufficient,
      :final available,
    ) =>
      l.errorStockInsufficient(
        formatAmount(context, available ?? 0, widget.part.unit),
      ),
    StockChangeException(error: StockChangeError.invalidAmount) =>
      _integer ? l.errorStockInvalidInteger : l.errorStockInvalid,
    ForbiddenFailure() => l.errorStockForbidden,
    _ => failureMessage(l, e),
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final from = widget.lot.storageLocation?.name ?? l.noStorageLocation;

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
          Text(l.moveTitle(from), style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(widget.part.name, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            key: const Key('move.target'),
            onPressed: _busy ? null : _pickTarget,
            icon: const Icon(Icons.place_outlined),
            label: Align(
              alignment: Alignment.centerLeft,
              child: Text(_target?.fullPath ?? l.moveChooseTarget),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('move.amount'),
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
              helperText: l.moveAmountHint(
                formatAmount(context, widget.lot.amount, widget.part.unit),
              ),
            ),
            onChanged: (_) => setState(() => _error = null),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _comment,
            enabled: !_busy,
            decoration: InputDecoration(labelText: l.commentLabel),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _errorText(l, _error!),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('move.submit'),
            onPressed: _busy ? null : _submit,
            icon: _busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.swap_horiz),
            label: Text(l.move),
          ),
        ],
      ),
    );
  }
}
