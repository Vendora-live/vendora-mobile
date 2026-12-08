import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/store.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/skeleton.dart';
import 'store_widgets.dart';
import 'stores_controller.dart';

/// Paged list of stores; each row lazily shows the store's overall rating.
class StoresScreen extends ConsumerWidget {
  const StoresScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stores = ref.watch(storeListProvider);
    final notifier = ref.read(storeListProvider.notifier);
    return Scaffold(
      appBar: AppBar(title: Text('stores.title'.tr())),
      body: stores.when(
        loading: () => ListView.separated(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(VendoraTokens.screenPadding),
          itemCount: 6,
          separatorBuilder: (_, _) =>
              const SizedBox(height: VendoraTokens.gridGap),
          itemBuilder: (_, _) => const Skeleton(shape: SkeletonShape.listTile),
        ),
        error: (e, _) => ErrorRetryView(
          error: e,
          onRetry: () => ref.invalidate(storeListProvider),
        ),
        data: (state) => RefreshIndicator(
          color: context.tokens.primary,
          onRefresh: () async {
            try {
              ref.invalidate(storeListProvider);
              await ref.read(storeListProvider.future);
            } catch (_) {
              // The error is exposed through the AsyncValue.
            }
          },
          child: state.items.isEmpty
              ? LayoutBuilder(
                  builder: (context, c) => SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: c.maxHeight),
                      child: EmptyState(
                        icon: Icons.storefront_rounded,
                        title: 'stores.emptyTitle'.tr(),
                        message: 'stores.emptyHint'.tr(),
                      ),
                    ),
                  ),
                )
              : ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(VendoraTokens.screenPadding),
                  itemCount: state.items.length + (state.hasMore ? 1 : 0),
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: VendoraTokens.gridGap),
                  itemBuilder: (context, i) => i == state.items.length
                      ? PagedFooter(
                          key: ValueKey(state.nextPage),
                          loadMoreError: state.loadMoreError,
                          onLoadMore: notifier.loadMore,
                        )
                      : StoreTile(store: state.items[i]),
                ),
        ),
      ),
    );
  }
}

/// One store row: monogram, name, lazy rating line, chevron.
class StoreTile extends StatelessWidget {
  const StoreTile({super.key, required this.store});

  final Store store;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Material(
      key: Key('store.tile.${store.id}'),
      color: t.card,
      borderRadius: BorderRadius.circular(t.radiusCard),
      child: InkWell(
        borderRadius: BorderRadius.circular(t.radiusCard),
        onTap: () => context.push('/individual/stores/${store.id}'),
        child: Padding(
          padding: const EdgeInsets.all(VendoraTokens.s12),
          child: Row(
            children: [
              StoreAvatar(id: store.id, initial: store.initial),
              const SizedBox(width: VendoraTokens.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      store.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: tt.titleSmall!.copyWith(color: t.fg),
                    ),
                    const SizedBox(height: VendoraTokens.s4),
                    StoreRatingLine(storeId: store.id),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: t.muted),
            ],
          ),
        ),
      ),
    );
  }
}
