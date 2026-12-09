import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/models/category.dart';
import 'package:vendora_mobile/core/api/endpoints.dart';
import 'package:vendora_mobile/core/models/product.dart';
import 'package:vendora_mobile/core/utils/image_url.dart';

// Shaped exactly like backend DtoProduct / DtoProductImage / DtoCategory.
const _productJson = {
  'id': 12,
  'createdAt': '2026-01-02T10:00:00',
  'updatedAt': '2026-01-03T10:00:00',
  'name': 'Lamp',
  'description': 'Desk lamp',
  'primaryImageUrl': 'https://cdn.test/a.jpg',
  'images': [
    {
      'id': 1,
      'imageUrl': 'https://cdn.test/a.jpg',
      'displayOrder': 0,
      'isPrimary': false,
    },
    {
      'id': 2,
      'imageUrl': 'https://cdn.test/b.jpg',
      'displayOrder': 1,
      'isPrimary': true,
    },
  ],
  'sku': 'LMP-1',
  'unitPrice': 49.9,
  'stockQuantity': 7,
  'storeId': 3,
  'categoryName': 'Home',
};

void main() {
  group('Product.fromJson (backend DtoProduct)', () {
    test('maps the fields the backend sends', () {
      final p = Product.fromJson(Map<String, dynamic>.from(_productJson));
      expect(p.id, 12);
      expect(p.name, 'Lamp');
      expect(p.description, 'Desk lamp');
      expect(p.unitPrice, 49.9);
      expect(p.stockQuantity, 7);
      expect(p.sku, 'LMP-1');
      expect(p.storeId, 3);
      expect(p.categoryName, 'Home');
      expect(p.images, hasLength(2));
      expect(p.images[1].isPrimary, isTrue);
    });

    test('primaryImageUrl prefers the primary image', () {
      final p = Product.fromJson(Map<String, dynamic>.from(_productJson));
      expect(p.primaryImageUrl, 'https://cdn.test/b.jpg');
    });

    test('ProductImage resolves every backend url shape', () {
      ProductImage img(String url) =>
          ProductImage.fromJson({'id': 1, 'imageUrl': url, 'isPrimary': true});

      expect(
        img('/uploads/a.jpg').image,
        NetworkImageSource('${Endpoints.baseUrl}/uploads/a.jpg'),
      );
      expect(
        img('a.jpg').image,
        NetworkImageSource('${Endpoints.baseUrl}/uploads/a.jpg'),
      );
      expect(img('a.jpg').imageUrl, '${Endpoints.baseUrl}/uploads/a.jpg');
      expect(
        img('categories/cat-apparel.jfif').image,
        const AssetImageSource('assets/images/categories/cat-apparel.jfif'),
      );
      expect(img('categories/cat-apparel.jfif').imageUrl, '');
      expect(img('https://cdn.test/a.jpg').imageUrl, 'https://cdn.test/a.jpg');
    });

    test('primaryImage follows the primary image, none when no images', () {
      final p = Product.fromJson(Map<String, dynamic>.from(_productJson));
      expect(
        p.primaryImage,
        const NetworkImageSource('https://cdn.test/b.jpg'),
      );
      final empty = Product.fromJson({
        'id': 1,
        'name': 'X',
        'unitPrice': 1,
        'stockQuantity': 1,
      });
      expect(empty.primaryImage, isA<NoImageSource>());
    });

    test('integer unitPrice and absent optional fields do not throw', () {
      final p = Product.fromJson({
        'id': 1,
        'name': 'X',
        'unitPrice': 10,
        'stockQuantity': 1,
      });
      expect(p.unitPrice, 10.0);
      expect(p.images, isEmpty);
      expect(p.primaryImageUrl, isNull);
      expect(p.categoryName, isNull);
      expect(p.averageRating, isNull);
    });

    test('backend ids sent as longs/ints stay usable', () {
      final p = Product.fromJson(Map<String, dynamic>.from(_productJson));
      expect(p.storeId, isA<int>());
    });
  });

  group('Product.toJson (local snapshot, e.g. recently viewed)', () {
    test('round-trips through fromJson, images included', () {
      final src = Product.fromJson({
        ...Map<String, dynamic>.from(_productJson),
        'images': [
          {'id': 1, 'imageUrl': 'https://cdn.test/a.jpg', 'isPrimary': false},
          {'id': 2, 'imageUrl': 'b.jpg', 'isPrimary': true},
          {'id': 3, 'imageUrl': 'categories/x.jfif', 'isPrimary': false},
        ],
      });
      final p = Product.fromJson(src.toJson());
      expect(p.id, src.id);
      expect(p.name, src.name);
      expect(p.description, src.description);
      expect(p.unitPrice, src.unitPrice);
      expect(p.stockQuantity, src.stockQuantity);
      expect(p.sku, src.sku);
      expect(p.categoryId, src.categoryId);
      expect(p.categoryName, src.categoryName);
      expect(p.storeId, src.storeId);
      expect(p.storeName, src.storeName);
      expect(p.averageRating, src.averageRating);
      expect(p.reviewCount, src.reviewCount);
      expect(p.images.map((i) => i.image), src.images.map((i) => i.image));
      expect(p.images.map((i) => i.isPrimary), [false, true, false]);
      expect(p.primaryImage, src.primaryImage);
    });
  });

  group('Category.fromJson (backend DtoCategory)', () {
    test('maps id and name, ignores parentId/timestamps', () {
      final c = Category.fromJson({
        'id': 4,
        'createdAt': '2026-01-02T10:00:00',
        'updatedAt': '2026-01-02T10:00:00',
        'name': 'Home',
        'parentId': null,
      });
      expect(c.id, 4);
      expect(c.name, 'Home');
    });
  });
}
