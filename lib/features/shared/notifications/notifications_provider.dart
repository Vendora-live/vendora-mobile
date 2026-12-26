import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/app_notification.dart';
import '../../../core/services/notification_service.dart';
import '../providers/auth_provider.dart';
import '../providers/paged_list_notifier.dart';

class NotificationsState {
  const NotificationsState({this.unread = 0, this.page, this.error});

  final int unread;

  /// Null until the list was opened once.
  final PagedState<AppNotification>? page;

  /// Why the first page could not be loaded.
  final Object? error;
}

/// The bell: unread counter and list. The backend holds the read state, so
/// phone and web always show the same.
class NotificationsNotifier extends Notifier<NotificationsState> {
  /// Grows with every sign-in / sign-out: an answer to an older one is dropped.
  int _session = 0;

  NotificationService get _service => ref.read(notificationServiceProvider);

  @override
  NotificationsState build() {
    ref.watch(authProvider.select((u) => u?.userId));
    _session++;
    return const NotificationsState();
  }

  /// Reads the counter again, and the list when it was opened before.
  Future<void> refresh() async {
    final session = _session;
    await Future.wait([
      _service
          .unreadCount()
          .then((count) {
            if (session == _session) _set(unread: count);
          })
          // The bell is an extra: it stays as it is until the next refresh.
          .catchError((_) {}),
      if (state.page != null) load(),
    ]);
  }

  /// First page. A failure is shown only when there is no list to keep.
  Future<void> load() async {
    final session = _session;
    try {
      final result = await _service.getPage(page: 0);
      if (session != _session) return;
      _set(
        page: PagedState(items: result.content, hasMore: 1 < result.totalPages),
      );
    } catch (e) {
      if (session == _session && state.page == null) {
        state = NotificationsState(unread: state.unread, error: e);
      }
    }
  }

  Future<void> loadMore() async {
    final session = _session;
    final page = state.page;
    if (page == null || !page.hasMore || page.isLoadingMore) return;
    _set(page: page.copyWith(isLoadingMore: true, clearLoadMoreError: true));
    try {
      final result = await _service.getPage(page: page.nextPage);
      final now = state.page;
      // Reloaded from the start meanwhile: this page would leave a gap.
      if (session != _session || now == null || !now.isLoadingMore) return;
      final known = {for (final n in now.items) n.id};
      _set(
        page: now.copyWith(
          items: [
            ...now.items,
            ...result.content.where((n) => !known.contains(n.id)),
          ],
          nextPage: page.nextPage + 1,
          hasMore: page.nextPage + 1 < result.totalPages,
          isLoadingMore: false,
        ),
      );
    } catch (e) {
      final now = state.page;
      if (session != _session || now == null) return;
      _set(page: now.copyWith(isLoadingMore: false, loadMoreError: e));
    }
  }

  /// A live entry; false when it is in the list already.
  bool receive(AppNotification n) {
    final page = state.page;
    if (page != null && page.items.any((other) => other.id == n.id)) {
      return false;
    }
    _set(
      unread: state.unread + 1,
      page: page?.copyWith(items: [n, ...page.items]),
    );
    return true;
  }

  Future<void> markRead(AppNotification n) async {
    if (n.isRead) return;
    _set(
      unread: state.unread > 0 ? state.unread - 1 : 0,
      page: _reading((other) => other.id == n.id),
    );
    await _send(() => _service.markRead(n.id));
  }

  Future<void> markAllRead() async {
    _set(unread: 0, page: _reading((_) => true));
    await _send(_service.markAllRead);
  }

  PagedState<AppNotification>? _reading(bool Function(AppNotification) which) {
    final page = state.page;
    return page?.copyWith(
      items: [for (final n in page.items) which(n) ? n.read() : n],
    );
  }

  /// Shown as read already; when the backend refuses, its state comes back.
  Future<void> _send(Future<void> Function() call) async {
    try {
      await call();
    } catch (_) {
      await refresh();
    }
  }

  void _set({int? unread, PagedState<AppNotification>? page}) {
    state = NotificationsState(
      unread: unread ?? state.unread,
      page: page ?? state.page,
      error: page == null ? state.error : null,
    );
  }
}

final notificationsProvider =
    NotifierProvider<NotificationsNotifier, NotificationsState>(
      NotificationsNotifier.new,
    );
