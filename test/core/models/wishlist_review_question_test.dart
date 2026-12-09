import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/models/product_question.dart';
import 'package:vendora_mobile/core/models/review.dart';
import 'package:vendora_mobile/core/models/wishlist_item.dart';

void main() {
  test('WishlistItem.fromJson maps DtoWishlistResponse', () {
    final i = WishlistItem.fromJson({
      'id': 3,
      'productId': 11,
      'productName': 'Headphones',
      'primaryImageUrl': '/uploads/products/h.jpg',
      'unitPrice': 1249.9,
      'categoryName': 'Electronics',
      'storeId': 2,
      'storeName': 'TeknoMarket',
      'stockQuantity': 5,
    });
    expect(i.productId, 11);
    expect(i.productName, 'Headphones');
    expect(i.unitPrice, 1249.9);
    expect(i.storeId, 2);
    expect(i.stockQuantity, 5);
    final p = i.toProduct();
    expect(p.id, 11);
    expect(p.name, 'Headphones');
    expect(p.storeName, 'TeknoMarket');
    expect(p.primaryImage.networkUrl, contains('/uploads/products/h.jpg'));
  });

  test('WishlistItem tolerates missing optional fields', () {
    final i = WishlistItem.fromJson({
      'productId': 1,
      'productName': 'X',
      'unitPrice': 5,
    });
    expect(i.stockQuantity, 0);
    expect(i.storeId, isNull);
    expect(i.toProduct().images, isEmpty);
  });

  test('Review.fromJson maps DtoReview', () {
    final r = Review.fromJson({
      'id': 9,
      'createdAt': '2026-12-01T10:30:00',
      'productId': 11,
      'userId': 4,
      'reviewerName': 'F*** D***',
      'starRating': 4,
      'commentText': 'Great',
      'sentiment': 'POSITIVE',
    });
    expect(r.id, 9);
    expect(r.reviewerName, 'F*** D***');
    expect(r.starRating, 4);
    expect(r.commentText, 'Great');
    expect(r.createdAt, DateTime(2026, 12, 1, 10, 30));
  });

  test('Review.fromJson maps productName, null when absent', () {
    final r = Review.fromJson({
      'id': 9,
      'productId': 11,
      'starRating': 4,
      'productName': 'Headphones',
    });
    expect(r.productName, 'Headphones');
    expect(
      Review.fromJson({'id': 1, 'productId': 2, 'starRating': 5}).productName,
      isNull,
    );
  });

  test('ProductQuestion.fromJson maps customerName and createdAt', () {
    final q = ProductQuestion.fromJson({
      'id': 5,
      'productId': 11,
      'questionText': 'Works?',
      'answered': false,
      'customerName': 'F*** D***',
      'createdAt': '2026-12-01T10:30:00',
    });
    expect(q.customerName, 'F*** D***');
    expect(q.createdAt, DateTime(2026, 12, 1, 10, 30));
    final bare = ProductQuestion.fromJson({
      'id': 6,
      'productId': 11,
      'questionText': 'x',
      'answered': false,
    });
    expect(bare.customerName, isNull);
    expect(bare.createdAt, isNull);
  });

  test('Review without comment or date', () {
    final r = Review.fromJson({'id': 1, 'productId': 2, 'starRating': 5});
    expect(r.commentText, isNull);
    expect(r.createdAt, isNull);
    expect(r.reviewerName, '***');
  });

  test('ProductQuestion.fromJson maps DtoProductQuestion', () {
    final q = ProductQuestion.fromJson({
      'id': 5,
      'productId': 11,
      'productName': 'Headphones',
      'questionText': 'Works with iPhone?',
      'answerText': 'Yes',
      'answeredAt': '2026-12-02T09:00:00',
      'answered': true,
    });
    expect(q.questionText, 'Works with iPhone?');
    expect(q.answerText, 'Yes');
    expect(q.answered, isTrue);
    final pending = ProductQuestion.fromJson({
      'id': 6,
      'productId': 11,
      'questionText': 'Case included?',
      'answered': false,
    });
    expect(pending.answered, isFalse);
    expect(pending.answerText, isNull);
  });
}
