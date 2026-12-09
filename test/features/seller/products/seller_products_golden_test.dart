import 'package:flutter/material.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/product.dart';
import 'package:vendora_mobile/core/services/seller_service.dart';
import 'package:vendora_mobile/features/seller/products/seller_products_screen.dart';
import 'package:vendora_mobile/core/theme/seller_theme.dart';

import '../../../support/screen_golden.dart';
import '../../../support/signed_in.dart';

class _MockSellerService extends Mock implements SellerService {}

Product _p(int id, String name, double price, int stock) => Product(
  id: id,
  name: name,
  sku: 'SKU-$id',
  unitPrice: price,
  stockQuantity: stock,
);

void main() {
  final service = _MockSellerService();
  final items = [
    _p(1, 'Wireless Headphones', 1299.9, 3),
    _p(2, 'Ceramic Mug Set', 249, 0),
    _p(3, 'Standing Desk Lamp', 599.5, 42),
    _p(4, 'Canvas Backpack', 799, 18),
  ];
  when(() => service.getProducts(7, size: any(named: 'size'))).thenAnswer(
    (_) async => PageableResponse(
      content: items,
      totalPages: 1,
      totalElements: items.length,
      pageNumber: 0,
    ),
  );

  screenGolden(
    'seller_products',
    overrides: [
      ...signedInOverrides(role: 'CORPORATE', storeId: 7),
      sellerServiceProvider.overrideWithValue(service),
    ],
    home: () => Builder(
      builder: (context) => Theme(
        data: sellerTheme(Theme.of(context)),
        child: const Scaffold(body: SellerProductsScreen()),
      ),
    ),
  );
}
