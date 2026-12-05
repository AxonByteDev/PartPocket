import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/api/models/part.dart';
import '../../../core/ui/failure_messages.dart';
import '../../../l10n/app_localizations.dart';
import '../application/parts_providers.dart';
import '../data/parts_repository.dart';
import 'part_widgets.dart';

enum StockChangeMode { withdraw, add }

/// Bottom-Sheet zum Entnehmen/Hinzufügen. Gibt den aktualisierten Bestand
/// zurück oder `null`, wenn abgebrochen wurde.
Future<PartLot?> showStockChangeSheet(
  BuildContext context, {
  required Part part,
  required PartLot lot,
  required StockChangeMode mode,
  double? initialAmount,
  String? initialComment,
}) => showModalBottomSheet<PartLot>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (_) => _StockChangeSheet(
    part: part,
    lot: lot,
    mode: mode,
    initialAmount: initialAmount,
    initialComment: initialComment,
  ),
);

class _StockChangeSheet extends ConsumerStatefulWidget {
  const _StockChangeSheet({
    required this.part,
    required this.lot,
    required this.mode,
    this.initialAmount,
    this.initialComment,
  });

  final Part part;
  final PartLot lot;
  final StockChangeMode mode;
  final double? initialAmount;
  final String? initialComment;

  @override
  ConsumerState<_StockChangeSheet> createState() => _StockChangeSheetState();
}

class _StockChangeSheetState extends ConsumerState<_StockChangeSheet> {
  late final _amount = TextEditingController(
    text: _formatInitial(widget.initialAmount ?? 1),
  );
  late final _comment = TextEditingController(text: widget.initialComment);

  static String _formatInitial(double v) =>
      v == v.roundToDouble() ? v.round().toString() : v.toString();
  bool _busy = false;
  Object? _error;

  bool get _integer => widget.part.usesIntegerAmounts;

  @override
  void dispose() {
    _amount.dispose();
    _comment.dispose();
    super.dispose();
  }

  double? _parse() => double.tryParse(_amount.text.trim().replaceAll(',', '.'));

  void _step(int by) {
    final current = _parse() ?? 0;
    final next = (current + by).clamp(1, double.infinity);
    _amount.text = _integer ? next.round().toString() : next.toString();
    setState(() {});
  }

  Future<void> _submit() async {
    final value = _parse();
    if (value == null || value <= 0) {
      setState(
        () =>
            _error = const StockChangeException(StockChangeError.invalidAmount),
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final updated = await ref
          .read(partsRepositoryProvider)
          .changeStock(
            lotId: widget.lot.id,
            delta: widget.mode == StockChangeMode.withdraw ? -value : value,
            integerOnly: _integer,
            comment: _comment.text,
          );
      if (mounted) Navigator.pop(context, updated);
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
      _integer && (_parse() ?? 0) > 0
          ? l.errorStockInvalidInteger
          : l.errorStockInvalid,
    ForbiddenFailure() => l.errorStockForbidden,
    _ => failureMessage(l, e),
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final location = widget.lot.storageLocation?.name ?? l.noStorageLocation;
    final withdraw = widget.mode == StockChangeMode.withdraw;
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
          Text(
            withdraw
                ? l.stockChangeTitleWithdraw(location)
                : l.stockChangeTitleAdd(location),
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(widget.part.name, style: theme.textTheme.bodyMedium),
          Text(
            l.stockCurrent(
              formatAmount(context, widget.lot.amount, widget.part.unit),
            ),
            style: theme.textTheme.bodySmall,
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              IconButton.filledTonal(
                onPressed: _busy ? null : () => _step(-1),
                icon: const Icon(Icons.remove),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  key: const Key('stock.amount'),
                  controller: _amount,
                  enabled: !_busy,
                  autofocus: true,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                  keyboardType: TextInputType.numberWithOptions(
                    decimal: !_integer,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      _integer ? RegExp(r'[0-9]') : RegExp(r'[0-9.,]'),
                    ),
                  ],
                  decoration: InputDecoration(
                    labelText: l.amountLabel,
                    suffixText: widget.part.unit?.unit,
                  ),
                  onChanged: (_) => setState(() => _error = null),
                ),
              ),
              const SizedBox(width: 12),
              IconButton.filledTonal(
                onPressed: _busy ? null : () => _step(1),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _comment,
            enabled: !_busy,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _submit(),
            decoration: InputDecoration(labelText: l.commentLabel),
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(
              _errorText(l, _error!),
              style: TextStyle(color: theme.colorScheme.error),
            ),
            if (_error is ApiFailure &&
                failureDetail(_error!) != null &&
                _error is! ForbiddenFailure)
              Text(failureDetail(_error!)!, style: theme.textTheme.bodySmall),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('stock.submit'),
            onPressed: _busy ? null : _submit,
            icon: _busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(
                    withdraw
                        ? Icons.remove_circle_outline
                        : Icons.add_circle_outline,
                  ),
            label: Text(withdraw ? l.withdraw : l.add),
          ),
        ],
      ),
    );
  }
}
