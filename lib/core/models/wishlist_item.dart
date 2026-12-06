import 'product.dart';

/// `DtoWishlistResponse`: a favourited product with the fields a card needs.
class WishlistItem {
  final int id;
  final int productId;
  final String productName;
  final String? primaryImageUrl;
  final double unitPrice;
  final String? categoryName;
  final int? storeId;
  final String? storeName;
  final int stockQuantity;

  const WishlistItem({
    this.id = 0,
    required this.productId,
    required this.productName,
    this.primaryImageUrl,
    required this.unitPrice,
    this.categoryName,
    this.storeId,
    this.storeName,
    this.stockQuantity = 0,
  });

  factory WishlistItem.fromJson(Map<String, dynamic> json) => WishlistItem(
    id: (json['id'] as num?)?.toInt() ?? 0,
    productId: (json['productId'] as num).toInt(),
    productName: json['productName'] ?? '',
    primaryImageUrl: json['primaryImageUrl'],
    unitPrice: (json['unitPrice'] as num).toDouble(),
    categoryName: json['categoryName'],
    storeId: (json['storeId'] as num?)?.toInt(),
    storeName: json['storeName'],
    stockQuantity: (json['stockQuantity'] as num?)?.toInt() ?? 0,
  );

  /// Lets the favourites grid reuse the shared product tile / card.
  Product toProduct() => Product(
    id: productId,
    name: productName,
    unitPrice: unitPrice,
    stockQuantity: stockQuantity,
    categoryName: categoryName,
    storeId: storeId,
    storeName: storeName,
    images: primaryImageUrl == null || primaryImageUrl!.isEmpty
        ? const []
        : [ProductImage(id: 0, imageUrl: primaryImageUrl!, isPrimary: true)],
  );
}
