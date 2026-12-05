import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/api/api_providers.dart';
import '../../../core/ui/failure_messages.dart';
import '../../../core/ui/share.dart';
import '../../../l10n/app_localizations.dart';
import '../../parts/presentation/part_detail_screen.dart';
import '../../parts/presentation/part_widgets.dart';
import '../data/shopping_repository.dart';

final shoppingListProvider = FutureProvider.autoDispose<List<ShoppingItem>>((
  ref,
) {
  final api = ref.watch(partDbApiProvider);
  if (api == null) throw StateError('not logged in');
  return ShoppingRepository(api).load();
});

/// Bauteile unter Mindestbestand und Bestände mit "Nachfüllen".
class ShoppingListScreen extends ConsumerWidget {
  const ShoppingListScreen({super.key});

  String _amount(BuildContext context, ShoppingItem i) =>
      i.belowMinimum ? formatAmount(context, i.missing, i.part.unit) : '';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context);
    final async = ref.watch(shoppingListProvider);
    final items = async.value ?? const <ShoppingItem>[];

    return Scaffold(
      appBar: AppBar(
        title: Text(l.shoppingTitle),
        actions: [
          if (items.isNotEmpty)
            Builder(
              builder: (context) => IconButton(
                tooltip: l.shoppingShare,
                icon: const Icon(Icons.ios_share),
                onPressed: () => shareText(
                  context,
                  shoppingListText(items, amount: (i) => _amount(context, i)),
                  subject: l.shoppingTitle,
                ),
              ),
            ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => ref.refresh(shoppingListProvider.future),
        child: switch (async) {
          AsyncValue(:final error?) when async.value == null => ListView(
            padding: const EdgeInsets.all(16),
            children: [
              ErrorBanner(error),
              TextButton(
                onPressed: () => ref.invalidate(shoppingListProvider),
                child: Text(l.retry),
              ),
            ],
          ),
          AsyncValue(:final value?) when value.isEmpty => ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Icon(
                Icons.shopping_cart_outlined,
                size: 48,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 12),
              Text(l.shoppingEmpty, textAlign: TextAlign.center),
            ],
          ),
          AsyncValue(:final value?) => ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: value.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) => _ShoppingTile(item: value[i]),
          ),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ),
    );
  }
}

class _ShoppingTile extends StatelessWidget {
  const _ShoppingTile({required this.item});
  final ShoppingItem item;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final p = item.part;
    final o = item.order;
    final url = o?.url == null ? null : Uri.tryParse(o!.url!);

    return ListTile(
      leading: PartThumbnail(part: p, size: 44, enlargeOnTap: true),
      title: Text(p.name),
      onTap: () => context.push('/parts/${p.id}'),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (item.belowMinimum)
            Text(
              l.shoppingMissing(
                formatAmount(context, item.missing, p.unit),
                formatAmount(context, p.minAmount, p.unit),
                formatAmount(context, p.totalInstock, p.unit),
              ),
              style: TextStyle(
                color: theme.colorScheme.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          if (item.refillLots.isNotEmpty)
            Text(
              l.shoppingRefill(
                item.refillLots
                    .map(
                      (x) => x.storageLocation?.fullPath ?? l.noStorageLocation,
                    )
                    .toSet()
                    .join(', '),
              ),
            ),
          if (o != null)
            Text(
              [
                ?o.supplier?.name,
                if (o.supplierPartNumber.isNotEmpty) o.supplierPartNumber,
              ].join(' · '),
              style: theme.textTheme.bodySmall,
            ),
        ],
      ),
      trailing: url == null
          ? null
          : IconButton(
              tooltip: l.shoppingOpenShop,
              icon: const Icon(Icons.open_in_new),
              onPressed: () => openExternal(context, url),
            ),
    );
  }
}
