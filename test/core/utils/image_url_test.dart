import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/api/endpoints.dart';
import 'package:vendora_mobile/core/utils/image_url.dart';

void main() {
  final base = Endpoints.baseUrl;

  group('resolveImageUrl', () {
    test('null and empty/blank resolve to none', () {
      expect(resolveImageUrl(null), isA<NoImageSource>());
      expect(resolveImageUrl(''), isA<NoImageSource>());
      expect(resolveImageUrl('   '), isA<NoImageSource>());
    });

    test('http and https urls are kept as is', () {
      expect(
        resolveImageUrl('https://cdn.test/a.jpg'),
        const NetworkImageSource('https://cdn.test/a.jpg'),
      );
      expect(
        resolveImageUrl('http://cdn.test/a.jpg'),
        const NetworkImageSource('http://cdn.test/a.jpg'),
      );
    });

    test('/uploads/... is prefixed with the base url', () {
      expect(
        resolveImageUrl('/uploads/products/x.jpg'),
        NetworkImageSource('$base/uploads/products/x.jpg'),
      );
    });

    test('any leading slash is prefixed with the base url', () {
      expect(
        resolveImageUrl('/files/x.jpg'),
        NetworkImageSource('$base/files/x.jpg'),
      );
    });

    test('bare filename resolves to base url + /uploads/', () {
      expect(
        resolveImageUrl('Black-Oversize-Hoodie.jpg'),
        NetworkImageSource('$base/uploads/Black-Oversize-Hoodie.jpg'),
      );
    });

    test('assets/ paths stay assets as is', () {
      expect(
        resolveImageUrl('assets/images/categories/cat-apparel.jfif'),
        const AssetImageSource('assets/images/categories/cat-apparel.jfif'),
      );
    });

    test('categories/x.jfif resolves to the bundled category asset', () {
      expect(
        resolveImageUrl('categories/cat-apparel.jfif'),
        const AssetImageSource('assets/images/categories/cat-apparel.jfif'),
      );
    });

    test('other relative paths that are not bundled resolve to none', () {
      expect(resolveImageUrl('products/x.jpg'), isA<NoImageSource>());
    });

    test('networkUrl / assetPath accessors', () {
      expect(const NetworkImageSource('https://a/b').networkUrl, 'https://a/b');
      expect(const NetworkImageSource('https://a/b').assetPath, isNull);
      expect(const AssetImageSource('assets/x').assetPath, 'assets/x');
      expect(const AssetImageSource('assets/x').networkUrl, isNull);
      expect(const NoImageSource().networkUrl, isNull);
      expect(const NoImageSource().assetPath, isNull);
    });
  });
}
