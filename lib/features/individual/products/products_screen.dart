import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/cart_provider.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/skeleton.dart';
import '../../shared/widgets/staggered_entrance.dart';
import 'product_grid.dart';
import 'products_controller.dart';

// Web'de mouse drag scroll için global behavior
class _DragScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
  };
}

/// Product list. [categoryId] / [search] (deep link from the Explore home)
/// are applied to [productListProvider] on entry; [autofocus] focuses the
/// search field.
class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({
    super.key,
    this.categoryId,
    this.search,
    this.autofocus = false,
  });

  final int? categoryId;
  final String? search;
  final bool autofocus;

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  late final TextEditingController _searchCtrl;
  late final FocusNode _focus = FocusNode();

  @override
  void initState() {
    super.initState();
    final notifier = ref.read(productListProvider.notifier);
    final hasParams = widget.categoryId != null || widget.search != null;
    _searchCtrl = TextEditingController(
      text: hasParams ? (widget.search ?? '') : notifier.search,
    );
    if (hasParams) {
      Future.microtask(
        () => notifier.setFilters(
          search: widget.search ?? '',
          categoryId: widget.categoryId,
        ),
      );
    }
    if (widget.autofocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focus.requestFocus();
      });
    }
    if (ref.read(authProvider) != null) {
      ref.read(cartProvider.notifier).load();
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onSearchSubmit() =>
      ref.read(productListProvider.notifier).setSearch(_searchCtrl.text);

  void _selectCategory(int? id) =>
      ref.read(productListProvider.notifier).selectCategory(id);

  void _back() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/individual/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final listAsync = ref.watch(productListProvider);
    ref.listen<AsyncValue<ProductListState>>(productListProvider, (prev, next) {
      final err = next.valueOrNull?.refreshError;
      if (err != null && err != prev?.valueOrNull?.refreshError) {
        final ex = AppException.from(err);
        final msg = ex is ValidationException && ex.message != null
            ? ex.message!
            : ex.messageKey.tr();
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(msg)));
      }
    });
    final categories = ref.watch(categoriesProvider).valueOrNull ?? const [];
    final selectedCategoryId = ref
        .read(productListProvider.notifier)
        .selectedCategoryId;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                VendoraTokens.s4,
                VendoraTokens.s8,
                VendoraTokens.screenPadding,
                VendoraTokens.s4,
              ),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_rounded),
                    tooltip: 'common.back'.tr(),
                    onPressed: _back,
                  ),
                  Expanded(child: _searchField(context)),
                ],
              ),
            ),
            if (categories.isNotEmpty)
              SizedBox(
                height: context.tokens.minTouch,
                child: ScrollConfiguration(
                  behavior: _DragScrollBehavior(),
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(
                      horizontal: VendoraTokens.screenPadding,
                    ),
                    itemCount: categories.length + 1,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: VendoraTokens.s8),
                    itemBuilder: (context, i) {
                      final all = i == 0;
                      final cat = all ? null : categories[i - 1];
                      return Center(
                        child: ChoiceChip(
                          label: Text(all ? 'products.all'.tr() : cat!.name),
                          selected: all
                              ? selectedCategoryId == null
                              : selectedCategoryId == cat!.id,
                          onSelected: (_) => _selectCategory(cat?.id),
                        ),
                      );
                    },
                  ),
                ),
              ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () =>
                    ref.read(productListProvider.notifier).refresh(),
                child: Stack(
                  children: [
                    Positioned.fill(child: _buildBody(listAsync)),
                    if (listAsync.valueOrNull?.isRefreshing ?? false)
                      const Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: LinearProgressIndicator(minHeight: 2),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _searchField(BuildContext context) {
    final t = context.tokens;
    return SizedBox(
      height: t.searchBarHeight,
      child: TextField(
        controller: _searchCtrl,
        focusNode: _focus,
        textInputAction: TextInputAction.search,
        textAlignVertical: TextAlignVertical.center,
        onSubmitted: (_) => _onSearchSubmit(),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'products.search'.tr(),
          isDense: true,
          contentPadding: EdgeInsets.zero,
          prefixIcon: const Icon(Icons.search_rounded, size: 20),
          suffixIcon: _searchCtrl.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.cancel_rounded, size: 18),
                  tooltip: 'products.clearSearch'.tr(),
                  onPressed: () {
                    _searchCtrl.clear();
                    _onSearchSubmit();
                  },
                )
              : null,
        ),
      ),
    );
  }

  EdgeInsets _padding(BuildContext context) => EdgeInsets.fromLTRB(
    VendoraTokens.screenPadding,
    VendoraTokens.s12,
    VendoraTokens.screenPadding,
    floatingNavClearance(context),
  );

  Widget _buildBody(AsyncValue<ProductListState> async) {
    final s = async.valueOrNull;
    if (s == null) {
      if (async.hasError) {
        // Scrollable so pull-to-refresh also works from the error state.
        return LayoutBuilder(
          builder: (context, c) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: c.maxHeight,
              child: ErrorRetryView(
                error: async.error!,
                onRetry: () => ref.read(productListProvider.notifier).refresh(),
              ),
            ),
          ),
        );
      }
      return GridView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: _padding(context),
        gridDelegate: productGridDelegate,
        itemCount: 6,
        itemBuilder: (_, _) => const Skeleton(shape: SkeletonShape.productCard),
      );
    }

    if (s.products.isEmpty) {
      return LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: SizedBox(
            height: c.maxHeight,
            child: EmptyState(
              icon: Icons.search_off_rounded,
              title: 'products.noProducts'.tr(),
            ),
          ),
        ),
      );
    }

    final notifier = ref.read(productListProvider.notifier);
    return StaggerScope(
      // A new filter replaces the list, so its items enter again.
      key: ValueKey((notifier.selectedCategoryId, notifier.search)),
      child: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          SliverPadding(
            padding: _padding(context),
            sliver: SliverGrid.builder(
              gridDelegate: productGridDelegate,
              itemCount: s.products.length + (s.isLoadingMore ? 2 : 0),
              itemBuilder: (context, i) {
                if (i >= s.products.length) {
                  return const Skeleton(shape: SkeletonShape.productCard);
                }
                scheduleLoadMore(ref, productListProvider, s, i);
                final p = s.products[i];
                return staggerFirst(
                  index: i,
                  id: p.id,
                  child: ProductTile(product: p, heroScope: 'list'),
                );
              },
            ),
          ),
          if (s.loadMoreError != null)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(bottom: VendoraTokens.s16),
                child: Column(
                  children: [
                    Text(
                      AppException.from(s.loadMoreError!).messageKey.tr(),
                      style: Theme.of(context).textTheme.labelMedium,
                    ),
                    AppButton(
                      label: 'common.retry'.tr(),
                      variant: AppButtonVariant.text,
                      icon: Icons.refresh_rounded,
                      onPressed: () =>
                          ref.read(productListProvider.notifier).loadMore(),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
