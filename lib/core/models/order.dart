// ignore_for_file: constant_identifier_names -- names must match the backend's UPPER_CASE status strings (used for JSON parsing and i18n keys).
import '../config/app_config.dart';

String _prefixUrl(String? raw) {
  if (raw == null || raw.isEmpty) return '';
  if (raw.startsWith('/')) return '${AppConfig.baseUrl}$raw';
  return raw;
}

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
  final List<OrderItem> items;
  final List<Order> subOrders;

  Order({
    required this.id,
    required this.status,
    required this.grandTotal,
    required this.createdAt,
    this.deliveredAt,
    this.items = const [],
    this.subOrders = const [],
  });

  factory Order.fromJson(Map<String, dynamic> json) => Order(
        id: json['id'],
        status: OrderStatus.fromString(json['status']?.toString()),
        grandTotal: (json['grandTotal'] as num? ?? 0).toDouble(),
        // Backend DtoOrder: `orderDate` is the real order date; createdAt is BaseDto audit.
        createdAt: (json['orderDate'] ?? json['createdAt'])?.toString() ?? '',
        deliveredAt: json['deliveredAt']?.toString(),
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
  final String? imageUrl;

  OrderItem({
    required this.id,
    required this.productId,
    required this.productName,
    required this.price,
    required this.quantity,
    this.imageUrl,
  });

  double get subtotal => price * quantity;

  factory OrderItem.fromJson(Map<String, dynamic> json) {
    final raw = _prefixUrl(json['productImageUrl']?.toString());
    return OrderItem(
      id: json['id'],
      productId: json['productId'] ?? 0,
      productName: json['productName']?.toString() ?? '',
      price: (json['price'] as num? ?? 0).toDouble(),
      quantity: json['quantity'] ?? 1,
      imageUrl: raw.isEmpty ? null : raw,
    );
  }
}

class CreateOrderRequest {
  final int? addressId;
  final String? note;

  CreateOrderRequest({this.addressId, this.note});

  Map<String, dynamic> toJson() => {
        if (addressId != null) 'addressId': addressId,
        if (note != null && note!.isNotEmpty) 'note': note,
      };
}
