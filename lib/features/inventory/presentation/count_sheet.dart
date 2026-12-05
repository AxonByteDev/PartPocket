import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../core/api/api_failure.dart';
import '../../../core/api/models/part.dart';
import '../../../core/ui/failure_messages.dart';
import '../../../core/ui/image_viewer.dart';
import '../../../l10n/app_localizations.dart';
import '../application/inventory_controller.dart';

/// Menge ohne bekannte Einheit: ganze Zahlen ohne Nachkommastellen.
String formatLotAmount(BuildContext context, double amount) {
  final locale = Localizations.localeOf(context).toLanguageTag();
  if (amount == amount.roundToDouble()) {
    return NumberFormat.decimalPattern(locale).format(amount.round());
  }
  return NumberFormat.decimalPatternDigits(
    locale: locale,
    decimalDigits: 3,
  ).format(amount).replaceFirst(RegExp(r'0+$'), '');
}

/// Zähl-Dialog: bestätigen ("Stimmt") oder korrigieren. Gibt den
/// aktualisierten Bestand zurück, `null` bei Abbruch.
Future<PartLot?> showCountSheet(BuildContext context, PartLot lot) =>
    showModalBottomSheet<PartLot>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => _CountSheet(lot: lot),
    );

class _CountSheet extends ConsumerStatefulWidget {
  const _CountSheet({required this.lot});
  final PartLot lot;

  @override
  ConsumerState<_CountSheet> createState() => _CountSheetState();
}

class _CountSheetState extends ConsumerState<_CountSheet> {
  late final TextEditingController _amount;
  bool _busy = false;
  Object? _error;
  bool _invalid = false;

  PartLot get lot => widget.lot;

  @override
  void initState() {
    super.initState();
    final a = lot.amount;
    _amount = TextEditingController(
      text: lot.instockUnknown
          ? ''
          : (a == a.roundToDouble() ? a.round().toString() : a.toString()),
    );
  }

  @override
  void dispose() {
    _amount.dispose();
    super.dispose();
  }

  double? _parse() => double.tryParse(_amount.text.trim().replaceAll(',', '.'));

  bool get _matches {
    final v = _parse();
    return v != null && !lot.instockUnknown && (v - lot.amount).abs() < 1e-9;
  }

  void _step(int by) {
    final next = ((_parse() ?? 0) + by).clamp(0, double.infinity);
    _amount.text = next == next.roundToDouble()
        ? next.round().toString()
        : next.toString();
    setState(() => _invalid = false);
  }

  Future<void> _save() async {
    final value = _parse();
    if (value == null || value < 0) {
      setState(() => _invalid = true);
      return;
    }
    final l = AppLocalizations.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final updated = await ref
          .read(inventoryProvider.notifier)
          .count(lot, value, comment: l.countDefaultComment);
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

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final value = _parse();
    final diff = value == null || lot.instockUnknown
        ? null
        : value - lot.amount;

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
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AttachmentThumbnail(
                attachment: ref.watch(inventoryProvider).pictureOf(lot),
                size: 72,
                icon: Icons.memory,
                useFullImage: true,
                enlargeOnTap: true,
                title: lot.part?.name,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  lot.part?.name ?? '#${lot.id}',
                  style: theme.textTheme.titleLarge,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            lot.storageLocation?.fullPath ?? l.noStorageLocation,
            style: theme.textTheme.bodyMedium,
          ),
          if (lot.description.isNotEmpty)
            Text(lot.description, style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          Text(
            lot.instockUnknown
                ? l.inventoryAmountUnknown
                : l.countExpected(formatLotAmount(context, lot.amount)),
            style: theme.textTheme.titleMedium,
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
                  key: const Key('count.amount'),
                  controller: _amount,
                  enabled: !_busy,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                  ],
                  decoration: InputDecoration(labelText: l.countFieldLabel),
                  onChanged: (_) => setState(() => _invalid = false),
                  onSubmitted: (_) => _save(),
                ),
              ),
              const SizedBox(width: 12),
              IconButton.filledTonal(
                onPressed: _busy ? null : () => _step(1),
                icon: const Icon(Icons.add),
              ),
            ],
          ),
          if (diff != null && diff.abs() > 1e-9) ...[
            const SizedBox(height: 8),
            Text(
              l.countDifference(
                '${diff > 0 ? '+' : '−'}${formatLotAmount(context, diff.abs())}',
              ),
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.tertiary),
            ),
          ],
          if (_invalid || _error != null) ...[
            const SizedBox(height: 12),
            Text(
              _invalid
                  ? l.countInvalid
                  : (_error is ForbiddenFailure
                        ? l.errorStockForbidden
                        : failureMessage(l, _error!)),
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton.icon(
            key: const Key('count.submit'),
            onPressed: _busy ? null : _save,
            icon: _busy
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Icon(_matches ? Icons.check : Icons.edit),
            label: Text(_matches ? l.countConfirm : l.countCorrect),
          ),
          if (lot.part != null)
            TextButton(
              onPressed: _busy
                  ? null
                  : () {
                      final router = GoRouter.of(context);
                      Navigator.pop(context);
                      router.push('/parts/${lot.part!.id}?lot=${lot.id}');
                    },
              child: Text(l.countOpenPart),
            ),
        ],
      ),
    );
  }
}
