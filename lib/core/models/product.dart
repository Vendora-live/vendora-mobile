import '../utils/image_url.dart';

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

  /// Local snapshot (e.g. recently viewed); [Product.fromJson] reads it back.
  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'unitPrice': unitPrice,
    'stockQuantity': stockQuantity,
    'sku': sku,
    'categoryId': categoryId,
    'categoryName': categoryName,
    'storeId': storeId,
    'storeName': storeName,
    'images': images.map((i) => i.toJson()).toList(),
    'averageRating': averageRating,
    'reviewCount': reviewCount,
  };

  String? get primaryImageUrl {
    if (images.isEmpty) return null;
    final primary = images.where((i) => i.isPrimary).firstOrNull;
    return primary?.imageUrl ?? images.first.imageUrl;
  }

  ImageSource get primaryImage {
    if (images.isEmpty) return const NoImageSource();
    return (images.where((i) => i.isPrimary).firstOrNull ?? images.first).image;
  }
}

class ProductImage {
  final int id;
  final ImageSource image;
  final bool isPrimary;

  /// [imageUrl] is the raw backend value; it is resolved via [resolveImageUrl].
  ProductImage({
    required this.id,
    required String imageUrl,
    required this.isPrimary,
  }) : image = resolveImageUrl(imageUrl);

  /// Network url for current screens; '' when the image is not a network one.
  String get imageUrl => image.networkUrl ?? '';

  /// Stores the resolved url/asset path; [resolveImageUrl] maps it back.
  Map<String, dynamic> toJson() => {
    'id': id,
    'imageUrl': image.networkUrl ?? image.assetPath ?? '',
    'isPrimary': isPrimary,
  };

  factory ProductImage.fromJson(Map<String, dynamic> json) {
    return ProductImage(
      id: json['id'],
      imageUrl: json['imageUrl'] ?? '',
      isPrimary: json['isPrimary'] ?? false,
    );
  }
}
