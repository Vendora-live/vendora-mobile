enum NotificationType {
  newOrder('NEW_ORDER'),
  orderShipped('ORDER_SHIPPED'),
  orderDelivered('ORDER_DELIVERED'),
  refundApproved('REFUND_APPROVED'),
  refundRejected('REFUND_REJECTED'),
  extraPaymentRefunded('EXTRA_PAYMENT_REFUNDED'),
  favoritePriceDropped('FAVORITE_PRICE_DROPPED'),

  /// Added to the backend after this app version was released.
  unknown('');

  const NotificationType(this.apiName);
  final String apiName;

  static NotificationType fromApi(String? name) =>
      values.firstWhere((t) => t.apiName == name, orElse: () => unknown);
}

/// One entry of the bell's list (backend `DtoNotification`).
class AppNotification {
  const AppNotification({
    required this.id,
    required this.type,
    required this.createdAt,
    this.orderId,
    this.productId,
    this.amount,
    this.productName,
    this.imageUrl,
    this.oldPrice,
    this.newPrice,
    this.readAt,
  });

  final int id;
  final NotificationType type;

  /// The seller's sub-order for [NotificationType.newOrder], otherwise the
  /// buyer's order number.
  final int? orderId;
  final int? productId;
  final double? amount;
  final String? productName;
  final String? imageUrl;
  final double? oldPrice;
  final double? newPrice;
  final DateTime createdAt;
  final DateTime? readAt;

  bool get isRead => readAt != null;

  AppNotification read() => AppNotification(
    id: id,
    type: type,
    createdAt: createdAt,
    orderId: orderId,
    productId: productId,
    amount: amount,
    productName: productName,
    imageUrl: imageUrl,
    oldPrice: oldPrice,
    newPrice: newPrice,
    readAt: readAt ?? DateTime.now(),
  );

  /// The data of a push message: strings only, just enough to open its page.
  factory AppNotification.fromPush(Map<String, dynamic> data) =>
      AppNotification(
        id: int.parse(data['id'] as String),
        type: NotificationType.fromApi(data['type'] as String?),
        orderId: int.tryParse(data['orderId'] as String? ?? ''),
        createdAt: DateTime.now(),
      );

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map<String, dynamic>? ?? const {};
    return AppNotification(
      id: (json['id'] as num).toInt(),
      type: NotificationType.fromApi(json['type'] as String?),
      orderId: (json['orderId'] as num?)?.toInt(),
      productId: (json['productId'] as num?)?.toInt(),
      amount: (data['amount'] as num?)?.toDouble(),
      productName: data['productName'] as String?,
      imageUrl: data['imageUrl'] as String?,
      oldPrice: (data['oldPrice'] as num?)?.toDouble(),
      newPrice: (data['newPrice'] as num?)?.toDouble(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      readAt: DateTime.tryParse(json['readAt'] as String? ?? ''),
    );
  }
}
