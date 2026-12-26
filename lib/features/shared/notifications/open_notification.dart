import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/app_notification.dart';
import 'notifications_provider.dart';

/// Reads the entry and opens [location] (null: nothing to open).
void openNotification(
  WidgetRef ref,
  GoRouter router,
  AppNotification n,
  String? location,
) {
  ref.read(notificationsProvider.notifier).markRead(n);
  if (location == null) return;
  // The seller's orders are a tab, not a page on top of another.
  if (location.startsWith('/seller/orders?')) {
    router.go(location);
  } else {
    router.push(location);
  }
}
