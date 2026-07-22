import '../config/app_config.dart';

class _AppBase {
  static String get url => AppConfig.baseUrl;
}

class Cart {
  final String cartId;
  final int userId;
  final List<CartItem> items;
  final double total;
  final double? discountedTotal;

  Cart({
    required this.cartId,
    required this.userId,
    this.items = const [],
    required this.total,
    this.discountedTotal,
  });

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);
  double get effectiveTotal => discountedTotal ?? total;

  factory Cart.fromJson(Map<String, dynamic> json) => Cart(
        cartId: json['cartId']?.toString() ?? '',
        userId: json['userId'] ?? 0,
        items: (json['items'] as List? ?? [])
            .map((e) => CartItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        total: (json['total'] as num? ?? 0).toDouble(),
        discountedTotal: json['discountedTotal'] != null
            ? (json['discountedTotal'] as num).toDouble()
            : null,
      );
}

class CartItem {
  final int itemId;
  final int productId;
  final String productName;
  final double unitPrice;
  final int quantity;
  final String? imageUrl;

  CartItem({
    required this.itemId,
    required this.productId,
    required this.productName,
    required this.unitPrice,
    required this.quantity,
    this.imageUrl,
  });

  double get subtotal => unitPrice * quantity;

  factory CartItem.fromJson(Map<String, dynamic> json) {
    String? rawUrl = json['imageUrl']?.toString();
    if (rawUrl != null && rawUrl.startsWith('/')) {
      rawUrl = '${_AppBase.url}$rawUrl';
    }
    return CartItem(
      itemId: json['itemId'] ?? json['id'] ?? 0,
      productId: json['productId'] ?? 0,
      productName: json['productName']?.toString() ?? '',
      unitPrice: (json['unitPrice'] as num? ?? 0).toDouble(),
      quantity: json['quantity'] ?? 1,
      imageUrl: rawUrl,
    );
  }
}
