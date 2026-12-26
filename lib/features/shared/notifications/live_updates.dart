import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/app_notification.dart';
import '../../../core/services/notification_service.dart';
import '../../individual/orders/order_detail_controller.dart';
import '../../individual/orders/orders_controller.dart';
import '../../individual/refunds/refunds_controller.dart';
import '../../individual/tracking/tracking_providers.dart';
import '../../seller/orders/seller_orders_controller.dart';
import '../../seller/today/today_provider.dart';
import 'notifications_provider.dart';

/// What a message makes out of date. Providers nobody watches are only marked:
/// they are read again when their screen opens.
final Map<NotificationType, List<ProviderOrFamily>> _outdated = {
  NotificationType.newOrder: [sellerOrdersProvider, sellerSummaryProvider],
  NotificationType.orderShipped: _order,
  NotificationType.orderDelivered: _order,
  NotificationType.refundApproved: _refund,
  NotificationType.refundRejected: _refund,
};
final List<ProviderOrFamily> _order = [
  ordersProvider,
  orderDetailProvider,
  shipmentByOrderProvider,
];
final List<ProviderOrFamily> _refund = [
  myRefundsProvider,
  refundByItemProvider,
  ordersProvider,
  orderDetailProvider,
];

const _retryAfterSeconds = [1, 2, 5, 15, 30];

/// The live connection while the app is in front: keeps the bell and the open
/// screens fresh and reconnects by itself. `LiveUpdatesHost` starts and stops it.
class LiveUpdates {
  LiveUpdates(this._ref);

  final Ref _ref;
  final _received = StreamController<AppNotification>.broadcast();
  final Set<ProviderOrFamily> _toRefresh = {};
  StreamSubscription<LiveEvent>? _connection;
  Timer? _retry;
  Timer? _settled;
  Timer? _refresh;
  int _failures = 0;
  bool _wasConnected = false;

  /// Entries that arrive while the app is open.
  Stream<AppNotification> get received => _received.stream;

  void start() {
    if (_connection != null || _retry != null) return;
    _failures = 0;
    _connect();
  }

  void stop() {
    _connection?.cancel();
    _connection = null;
    _retry?.cancel();
    _retry = null;
    _settled?.cancel();
    _refresh?.cancel();
    _toRefresh.clear();
  }

  void dispose() {
    stop();
    _received.close();
  }

  void _connect() {
    _connection = _ref
        .read(notificationServiceProvider)
        .live()
        .listen(
          _onEvent,
          onError: (_) => _lost(),
          onDone: _lost,
          cancelOnError: true,
        );
  }

  void _lost() {
    _connection = null;
    _settled?.cancel();
    final wait = _failures < _retryAfterSeconds.length
        ? _retryAfterSeconds[_failures++]
        : _retryAfterSeconds.last;
    _retry = Timer(Duration(seconds: wait), () {
      _retry = null;
      _connect();
    });
  }

  void _onEvent(LiveEvent event) {
    final bell = _ref.read(notificationsProvider.notifier);
    switch (event.name) {
      case 'connected':
        bell.refresh();
        // Anything may have changed while the connection was away.
        if (_wasConnected) _refreshSoon(_outdated.values.expand((p) => p));
        _wasConnected = true;
        // A server that accepts and hangs up at once must not be asked every
        // second, so only a connection that lasts resets the waiting time.
        _settled = Timer(const Duration(seconds: 30), () => _failures = 0);
      case 'notifications-read':
        bell.refresh();
      case 'notification':
        final n = AppNotification.fromJson(event.data);
        if (!bell.receive(n)) return;
        _received.add(n);
        _refreshSoon(_outdated[n.type] ?? const []);
    }
  }

  /// Several messages in a row are one refresh.
  void _refreshSoon(Iterable<ProviderOrFamily> providers) {
    _toRefresh.addAll(providers);
    _refresh?.cancel();
    _refresh = Timer(const Duration(milliseconds: 500), () {
      _toRefresh
        ..forEach(_ref.invalidate)
        ..clear();
    });
  }
}

final liveUpdatesProvider = Provider<LiveUpdates>((ref) {
  final live = LiveUpdates(ref);
  ref.onDispose(live.dispose);
  return live;
});
