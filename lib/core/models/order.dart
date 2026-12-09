// ignore_for_file: constant_identifier_names -- names must match the backend's UPPER_CASE status strings (used for JSON parsing and i18n keys).
import '../utils/image_url.dart';

enum OrderStatus {
  PENDING,
  PAID,
  PARTIALLY_SHIPPED,
  SHIPPED,
  PARTIALLY_DELIVERED,
  DELIVERED,
  PARTIALLY_REFUNDED,
  REFUNDED,
  CANCELLED;

  static OrderStatus fromString(String? value) => OrderStatus.values.firstWhere(
    (e) => e.name == value,
    orElse: () => OrderStatus.PENDING,
  );
}

class Order {
  final int id;
  final OrderStatus status;
  final double grandTotal;
  final String createdAt;
  final String? deliveredAt;
  final int? storeId;
  final String? storeName;

  /// Masked buyer name from the backend (`F*** D***`); null when absent.
  final String? customerName;
  final String? fullAddress;
  final List<OrderItem> items;
  final List<Order> subOrders;

  Order({
    required this.id,
    required this.status,
    required this.grandTotal,
    required this.createdAt,
    this.deliveredAt,
    this.storeId,
    this.storeName,
    this.customerName,
    this.fullAddress,
    this.items = const [],
    this.subOrders = const [],
  });

  /// Items to show for the order. A multi-store master order has no items of
  /// its own; they live in its sub-orders.
  List<OrderItem> get allItems =>
      items.isNotEmpty ? items : [for (final s in subOrders) ...s.allItems];

  /// Days left to request a refund (UI hint; the backend enforces the rule:
  /// DELIVERED and not `deliveredAt + 7 days` before now). Null when closed.
  int? refundDaysLeft(DateTime now) {
    if (status != OrderStatus.DELIVERED) return null;
    final at = DateTime.tryParse(deliveredAt ?? '');
    if (at == null) return null;
    final left = at.add(const Duration(days: 7)).difference(now);
    if (left.isNegative) return null;
    return (left.inMinutes / Duration.minutesPerDay).ceil().clamp(1, 7);
  }

  factory Order.fromJson(Map<String, dynamic> json) => Order(
    id: json['id'],
    status: OrderStatus.fromString(json['status']?.toString()),
    grandTotal: (json['grandTotal'] as num? ?? 0).toDouble(),
    // Backend DtoOrder: `orderDate` is the real order date; createdAt is BaseDto audit.
    createdAt: (json['orderDate'] ?? json['createdAt'])?.toString() ?? '',
    deliveredAt: json['deliveredAt']?.toString(),
    storeId: (json['storeId'] as num?)?.toInt(),
    storeName: json['storeName']?.toString(),
    customerName: json['customerName']?.toString(),
    fullAddress: json['fullAddress']?.toString(),
    items: (json['items'] as List? ?? [])
        .map((e) => OrderItem.fromJson(e as Map<String, dynamic>))
        .toList(),
    subOrders: (json['subOrders'] as List? ?? [])
        .map((e) => Order.fromJson(e as Map<String, dynamic>))
        .toList(),
  );
}

class OrderItem {
  final int id;
  final int productId;
  final String productName;
  final double price;
  final int quantity;
  final ImageSource image;

  /// [imageUrl] is the raw backend value; it is resolved via [resolveImageUrl].
  OrderItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.price,
    required this.quantity,
    String? imageUrl,
  }) : image = resolveImageUrl(imageUrl);

  /// Network url for current screens; null when not a network image.
  String? get imageUrl => image.networkUrl;

  double get subtotal => price * quantity;

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    return OrderItem(
      id: json['id'],
      productId: json['productId'] ?? 0,
      productName: json['productName']?.toString() ?? '',
      price: (json['price'] as num? ?? 0).toDouble(),
      quantity: json['quantity'] ?? 1,
      imageUrl: json['productImageUrl']?.toString(),
    );
  }
}

class CreateOrderRequest {
  final int addressId;

  CreateOrderRequest({required this.addressId});

  Map<String, dynamic> toJson() => {'addressId': addressId};
}
