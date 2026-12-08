import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/product.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/widgets/app_image.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/price_text.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/staggered_entrance.dart';
import '../../shared/widgets/value_switcher.dart';
import 'quick_edit_sheet.dart';
import 'seller_products_provider.dart';

/// Stock at or below this counts as low (fixed by the spec, includes 0).
const int lowStockThreshold = 5;

/// Seller product list: search, low-stock filter, quick price/stock edit.
/// New products are created on the web panel.
class SellerProductsScreen extends ConsumerStatefulWidget {
  const SellerProductsScreen({super.key, this.lowStockOnly = false});

  final bool lowStockOnly;

  @override
  ConsumerState<SellerProductsScreen> createState() =>
      _SellerProductsScreenState();
}

class _SellerProductsScreenState extends ConsumerState<SellerProductsScreen> {
  late bool _lowOnly = widget.lowStockOnly;
  String _query = '';
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearch(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 250), () {
      if (mounted) setState(() => _query = value.trim().toLowerCase());
    });
  }

  List<Product> _filter(List<Product> all) => all.where((p) {
    if (_lowOnly && p.stockQuantity > lowStockThreshold) return false;
    if (_query.isEmpty) return true;
    return p.name.toLowerCase().contains(_query) ||
        (p.sku ?? '').toLowerCase().contains(_query);
  }).toList();

  @override
  Widget build(BuildContext context) {
    final products = ref.watch(sellerProductsProvider);
    final tt = Theme.of(context).textTheme;
    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              VendoraTokens.screenPadding,
              VendoraTokens.s16,
              VendoraTokens.screenPadding,
              VendoraTokens.s12,
            ),
            child: Text('seller.products.title'.tr(), style: tt.headlineSmall),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: VendoraTokens.screenPadding,
            ),
            child: TextField(
              key: const Key('seller-search'),
              onChanged: _onSearch,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'seller.products.search'.tr(),
                prefixIcon: const Icon(Icons.search_rounded),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              VendoraTokens.screenPadding,
              VendoraTokens.s12,
              VendoraTokens.screenPadding,
              VendoraTokens.s8,
            ),
            child: FilterChip(
              key: const Key('seller-low-filter'),
              avatar: const Icon(Icons.warning_amber_rounded, size: 18),
              label: Text('seller.products.lowFilter'.tr()),
              selected: _lowOnly,
              showCheckmark: false,
              onSelected: (v) => setState(() => _lowOnly = v),
            ),
          ),
          Expanded(
            child: products.when(
              loading: () => ListView.separated(
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.all(VendoraTokens.screenPadding),
                itemCount: 6,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: VendoraTokens.gridGap),
                itemBuilder: (_, _) =>
                    const Skeleton(shape: SkeletonShape.listTile),
              ),
              error: (e, _) => ErrorRetryView(
                error: e,
                onRetry: () => ref.invalidate(sellerProductsProvider),
              ),
              data: (all) {
                final list = _filter(all);
                if (list.isEmpty) {
                  return EmptyState(
                    icon: Icons.inventory_2_outlined,
                    title: 'seller.products.empty'.tr(),
                    message: 'seller.products.emptySub'.tr(),
                  );
                }
                return StaggerScope(
                  child: RefreshIndicator(
                    color: context.tokens.primary,
                    onRefresh: () => ref.refresh(sellerProductsProvider.future),
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        VendoraTokens.screenPadding,
                        VendoraTokens.s4,
                        VendoraTokens.screenPadding,
                        context.tokens.floatingBarHeight + VendoraTokens.s32,
                      ),
                      itemCount: list.length + 1,
                      separatorBuilder: (_, _) =>
                          const SizedBox(height: VendoraTokens.gridGap),
                      itemBuilder: (context, i) {
                        if (i == list.length) return const _WebNote();
                        final p = list[i];
                        return staggerFirst(
                          index: i,
                          id: p.id,
                          variant: StaggerVariant.list,
                          child: _ProductRow(product: p),
                        );
                      },
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final p = product;
    final low = p.stockQuantity <= lowStockThreshold;
    final stockText = 'seller.products.stock'.tr(args: ['${p.stockQuantity}']);
    return Container(
      key: Key('seller-product-${p.id}'),
      padding: const EdgeInsets.all(VendoraTokens.s10),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(t.radiusCard),
        boxShadow: t.cardShadow,
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(t.radiusImage),
            child: AppImage(
              source: p.primaryImage,
              width: t.cartThumb,
              height: t.cartThumb,
            ),
          ),
          const SizedBox(width: VendoraTokens.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleSmall!.copyWith(color: t.fg),
                ),
                const SizedBox(height: VendoraTokens.s4),
                PriceText(p.unitPrice, animate: true),
                const SizedBox(height: VendoraTokens.s4),
                ValueSwitcher(
                  valueKey: p.stockQuantity,
                  alignment: Alignment.centerLeft,
                  child: low
                      ? Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ExcludeSemantics(
                              child: Icon(
                                Icons.warning_amber_rounded,
                                size: 16,
                                color: t.error,
                              ),
                            ),
                            const SizedBox(width: VendoraTokens.s4),
                            Flexible(
                              child: Text(
                                '${'seller.products.lowBadge'.tr()} · $stockText',
                                style: tt.labelMedium!.copyWith(
                                  color: t.error,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        )
                      : Text(
                          stockText,
                          style: tt.labelMedium!.copyWith(color: t.muted),
                        ),
                ),
              ],
            ),
          ),
          IconButton(
            key: Key('seller-product-edit-${p.id}'),
            tooltip: '${'seller.products.edit'.tr()}: ${p.name}',
            constraints: BoxConstraints(
              minWidth: t.minTouch,
              minHeight: t.minTouch,
            ),
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => showQuickEditSheet(context, p),
          ),
        ],
      ),
    );
  }
}

class _WebNote extends StatelessWidget {
  const _WebNote();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(top: VendoraTokens.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(Icons.info_outline_rounded, size: 18, color: t.muted),
          ),
          const SizedBox(width: VendoraTokens.s8),
          Expanded(
            child: Text(
              'seller.products.webAdd'.tr(),
              style: Theme.of(
                context,
              ).textTheme.bodySmall!.copyWith(color: t.muted),
            ),
          ),
        ],
      ),
    );
  }
}
