import 'dart:math' as math;

import '../../../core/api/models/part.dart';
import '../../../core/api/partdb_api.dart';

/// Ein Eintrag der Einkaufsliste.
class ShoppingItem {
  const ShoppingItem({
    required this.part,
    this.missing = 0,
    this.refillLots = const [],
  });

  /// Vollständiges Bauteil (mit Einkaufsinformationen).
  final Part part;

  /// Fehlmenge bis zum Mindestbestand (0 = Mindestbestand erreicht).
  final double missing;

  /// Bestände, die als "nachfüllen" markiert sind.
  final List<PartLot> refillLots;

  bool get belowMinimum => missing > 0;

  /// Erste nicht veraltete Bestellinformation mit Lieferant.
  OrderDetail? get order =>
      part.orderDetails.where((o) => !o.obsolete).firstOrNull ??
      part.orderDetails.firstOrNull;
}

class ShoppingRepository {
  ShoppingRepository(this._api, {this.concurrency = 4});
  final PartDbApi _api;
  final int concurrency;

  /// Bauteile unter Mindestbestand und Bestände mit "nachfüllen".
  Future<List<ShoppingItem>> load() async {
    final (withMin, refill) = await (
      _api.getPartsWithMinimum(),
      _api.getLotsNeedingRefill(),
    ).wait;

    final missing = <int, double>{
      for (final p in withMin)
        if (p.isBelowMinimum) p.id: p.minAmount - p.totalInstock,
    };
    final refillByPart = <int, List<PartLot>>{};
    for (final lot in refill) {
      final id = lot.part?.id;
      if (id != null) (refillByPart[id] ??= []).add(lot);
    }
    final ids = {...missing.keys, ...refillByPart.keys}.toList();

    // Listen enthalten Bestellinformationen nur als Referenz → Details laden.
    final parts = <int, Part>{};
    var next = 0;
    Future<void> worker() async {
      while (next < ids.length) {
        final id = ids[next++];
        parts[id] = await _api.getPart(id);
      }
    }

    await Future.wait(
      List.generate(math.min(concurrency, ids.length), (_) => worker()),
    );

    return [
      for (final id in ids)
        if (parts[id] != null)
          ShoppingItem(
            part: parts[id]!,
            missing: missing[id] ?? 0,
            refillLots: refillByPart[id] ?? const [],
          ),
    ]..sort(
      (a, b) => a.part.name.toLowerCase().compareTo(b.part.name.toLowerCase()),
    );
  }
}

/// Einkaufsliste als Text zum Teilen (z. B. in eine Notiz oder Mail).
String shoppingListText(
  List<ShoppingItem> items, {
  required String Function(ShoppingItem) amount,
}) {
  final b = StringBuffer();
  for (final i in items) {
    b.write('- ${i.part.name}');
    final a = amount(i);
    if (a.isNotEmpty) b.write(' ($a)');
    final o = i.order;
    if (o != null) {
      final supplier = o.supplier?.name;
      b.write(
        [
          '',
          ?supplier,
          if (o.supplierPartNumber.isNotEmpty) o.supplierPartNumber,
        ].join(' · '),
      );
      if (o.url != null) b.write('\n  ${o.url}');
    }
    b.writeln();
  }
  return b.toString().trimRight();
}
