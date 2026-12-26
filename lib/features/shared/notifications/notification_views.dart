import 'package:flutter/material.dart';
import '../../../core/models/app_notification.dart';

/// How one type looks and where it leads. Its texts are
/// `notifications.<type>.title` and `.body`.
class NotificationView {
  const NotificationView(this.icon, {this.location, this.action});

  final IconData icon;

  /// Null: nothing to open.
  final String? location;

  /// A second thing to do, next to opening [location].
  final ({String label, String location})? action;
}

NotificationView notificationView(AppNotification n) {
  final order = '/individual/orders/${n.orderId}';
  const refunds = '/individual/refunds';
  return switch (n.type) {
    NotificationType.newOrder => const NotificationView(
      Icons.inventory_2_rounded,
      location: '/seller/orders?tab=0',
    ),
    NotificationType.orderShipped => NotificationView(
      Icons.local_shipping_rounded,
      location: order,
    ),
    NotificationType.orderDelivered => NotificationView(
      Icons.where_to_vote_rounded,
      location: order,
      action: (label: 'notifications.review', location: '$order?review=1'),
    ),
    NotificationType.refundApproved => const NotificationView(
      Icons.check_circle_rounded,
      location: refunds,
    ),
    NotificationType.refundRejected => const NotificationView(
      Icons.assignment_return_rounded,
      location: refunds,
    ),
    NotificationType.extraPaymentRefunded => NotificationView(
      Icons.credit_card_rounded,
      location: order,
    ),
    NotificationType.favoritePriceDropped => NotificationView(
      Icons.local_offer_rounded,
      location: '/individual/products/${n.productId}',
    ),
    NotificationType.unknown => const NotificationView(
      Icons.notifications_rounded,
    ),
  };
}

String notificationTitleKey(AppNotification n) =>
    n.type == NotificationType.unknown
    ? 'notifications.unknown'
    : 'notifications.${n.type.apiName}.title';
