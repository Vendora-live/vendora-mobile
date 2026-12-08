import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/models/api_response.dart';
import '../../../core/models/wishlist_item.dart';
import '../../../core/services/wishlist_service.dart';
import 'auth_provider.dart';
import 'paged_list_notifier.dart';

/// Ids of the signed-in user's favourite products (empty for guests).
/// Watches the user id like the cart, so logout / account switch rebuilds it
/// and one user's hearts never show on another's session.
class WishlistIdsNotifier extends AsyncNotifier<Set<int>> {
  WishlistService get _service => ref.read(wishlistServiceProvider);
  final Set<int> _pending = {};

  // Bumped on every (re)build: results of an older session are dropped.
  int _epoch = 0;

  @override
  Future<Set<int>> build() async {
    _epoch++;
    final userId = ref.watch(authProvider.select((u) => u?.userId));
    if (userId == null) return <int>{};
    return _service.getMyProductIds();
  }

  /// Flips [productId] right away (optimistic). On failure the previous set
  /// is restored and the error rethrown for the caller to show. A second tap
  /// on a product whose request is still in flight is ignored.
  Future<void> toggle(int productId) async {
    if (ref.read(authProvider) == null || !_pending.add(productId)) return;
    final epoch = _epoch;
    try {
      final before = state.valueOrNull ?? await future;
      final adding = !before.contains(productId);
      state = AsyncData(
        adding ? {...before, productId} : ({...before}..remove(productId)),
      );
      try {
        if (adding) {
          await _addTolerant(productId);
        } else {
          await _service.removeByProduct(productId);
        }
      } catch (_) {
        if (epoch == _epoch) {
          final now = state.valueOrNull ?? before;
          state = AsyncData(
            adding ? ({...now}..remove(productId)) : {...now, productId},
          );
        }
        rethrow;
      }
      if (epoch == _epoch) ref.invalidate(wishlistItemsProvider);
    } finally {
      _pending.remove(productId);
    }
  }

  /// Already in the wishlist on the server = what the user wanted.
  Future<void> _addTolerant(int productId) async {
    try {
      await _service.add(productId);
    } catch (e) {
      final ex = AppException.from(e);
      if (ex is ValidationException &&
          ex.errorKey == 'WISHLIST_ALREADY_EXISTS') {
        return;
      }
      rethrow;
    }
  }
}

final wishlistIdsProvider =
    AsyncNotifierProvider<WishlistIdsNotifier, Set<int>>(
      WishlistIdsNotifier.new,
    );

/// Whether [productId] is a favourite (false while loading, for guests).
final isFavoriteProvider = Provider.family<bool, int>(
  (ref, productId) => ref.watch(
    wishlistIdsProvider.select(
      (s) => s.valueOrNull?.contains(productId) ?? false,
    ),
  ),
);

/// Paged favourites grid, keyed by user id so another account never sees it.
final wishlistItemsProvider = AsyncNotifierProvider.autoDispose
    .family<WishlistItemsNotifier, PagedState<WishlistItem>, int>(
      WishlistItemsNotifier.new,
    );

class WishlistItemsNotifier extends PagedListNotifier<WishlistItem, int> {
  @override
  Future<PageableResponse<WishlistItem>> fetchPage(int page) =>
      ref.read(wishlistServiceProvider).getMyItems(page: page);
}
