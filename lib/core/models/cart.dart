import '../utils/image_url.dart';

class Cart {
  final String cartId;
  final int userId;
  final List<CartItem> items;
  final double total;
  final double? discountedTotal;
  final String? appliedCouponCode;
  final double? discountAmount;

  Cart({
    required this.cartId,
    required this.userId,
    this.items = const [],
    required this.total,
    this.discountedTotal,
    this.appliedCouponCode,
    this.discountAmount,
  });

  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);
  double get effectiveTotal => discountedTotal ?? total;

  /// Maps backend DtoCart: id, userId, items, totalPrice, appliedCouponCode,
  /// discountAmount, finalTotal. [discountedTotal] is set only when a
  /// discount is actually applied.
  factory Cart.fromJson(Map<String, dynamic> json) {
    final discount = (json['discountAmount'] as num?)?.toDouble();
    final hasDiscount = discount != null && discount > 0;
    return Cart(
      cartId: json['id']?.toString() ?? '',
      userId: json['userId'] ?? 0,
      items: (json['items'] as List? ?? [])
          .map((e) => CartItem.fromJson(e as Map<String, dynamic>))
          .toList(),
      total: (json['totalPrice'] as num? ?? 0).toDouble(),
      discountedTotal: hasDiscount && json['finalTotal'] != null
          ? (json['finalTotal'] as num).toDouble()
          : null,
      appliedCouponCode: json['appliedCouponCode']?.toString(),
      discountAmount: discount,
    );
  }
}

class CartItem {
  final int itemId;
  final int productId;
  final String productName;
  final double unitPrice;
  final int quantity;
  final ImageSource image;

  /// [imageUrl] is the raw backend value; it is resolved via [resolveImageUrl].
  CartItem({
    required this.itemId,
    required this.productId,
    required this.productName,
    required this.unitPrice,
    required this.quantity,
    String? imageUrl,
  }) : image = resolveImageUrl(imageUrl);

  /// Network url for current screens; null when not a network image.
  String? get imageUrl => image.networkUrl;

  double get subtotal => unitPrice * quantity;

  factory CartItem.fromJson(Map<String, dynamic> json) {
    return CartItem(
      itemId: json['id'] ?? 0,
      productId: json['productId'] ?? 0,
      productName: json['productName']?.toString() ?? '',
      unitPrice: (json['productPrice'] as num? ?? 0).toDouble(),
      quantity: json['quantity'] ?? 1,
      imageUrl: json['productImageUrl']?.toString(),
    );
  }
}
