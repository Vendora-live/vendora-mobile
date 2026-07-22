import '../api/endpoints.dart';

class Product {
  final int id;
  final String name;
  final String? description;
  final double unitPrice;
  final int stockQuantity;
  final String? sku;
  final int? categoryId;
  final String? categoryName;
  final int? storeId;
  final String? storeName;
  final List<ProductImage> images;
  final double? averageRating;
  final int? reviewCount;

  Product({
    required this.id,
    required this.name,
    this.description,
    required this.unitPrice,
    required this.stockQuantity,
    this.sku,
    this.categoryId,
    this.categoryName,
    this.storeId,
    this.storeName,
    this.images = const [],
    this.averageRating,
    this.reviewCount,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'],
      name: json['name'] ?? '',
      description: json['description'],
      unitPrice: (json['unitPrice'] as num).toDouble(),
      stockQuantity: json['stockQuantity'] ?? 0,
      sku: json['sku'],
      categoryId: json['categoryId'],
      categoryName: json['categoryName'],
      storeId: json['storeId'],
      storeName: json['storeName'],
      images: (json['images'] as List? ?? [])
          .map((e) => ProductImage.fromJson(e))
          .toList(),
      averageRating: json['averageRating'] != null
          ? (json['averageRating'] as num).toDouble()
          : null,
      reviewCount: json['reviewCount'],
    );
  }

  String? get primaryImageUrl {
    if (images.isEmpty) return null;
    final primary = images.where((i) => i.isPrimary).firstOrNull;
    return primary?.imageUrl ?? images.first.imageUrl;
  }
}

class ProductImage {
  final int id;
  final String imageUrl;
  final bool isPrimary;

  ProductImage({
    required this.id,
    required this.imageUrl,
    required this.isPrimary,
  });

  factory ProductImage.fromJson(Map<String, dynamic> json) {
    String rawUrl = json['imageUrl'] ?? '';

    if (rawUrl.startsWith('/')) {
      // Relative path — backend base URL ile tamamla
      rawUrl = '${Endpoints.baseUrl}$rawUrl';
    } else if (!rawUrl.startsWith('http')) {
      // "categories/xxx.jfif" gibi asset path'ler veya geçersiz URL'ler
      // Network image olarak yüklenemez, fallback devreye girer.
      rawUrl = '';
    }

    return ProductImage(
      id: json['id'],
      imageUrl: rawUrl,
      isPrimary: json['isPrimary'] ?? false,
    );
  }
}
