import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/models/store.dart';

void main() {
  test('Store.fromJson reads DtoStore', () {
    final s = Store.fromJson({
      'id': 2,
      'createdAt': '2026-01-02T09:59:30',
      'updatedAt': '2026-01-02T09:59:30',
      'name': 'TeknoMarket',
      'status': 'OPEN',
      'ownerId': 9,
    });
    expect(s.id, 2);
    expect(s.name, 'TeknoMarket');
    expect(s.status, 'OPEN');
    expect(s.ownerId, 9);
  });

  test('Store.initial is the first letter, upper-cased', () {
    expect(const Store(id: 1, name: ' tekno').initial, 'T');
    expect(const Store(id: 1, name: '').initial, '?');
  });

  test('StoreScore.fromJson reads DtoStoreScore (ints become doubles)', () {
    final s = StoreScore.fromJson({
      'storeId': 2,
      'averageDeliveryRating': 4.7,
      'averageCommunicationRating': 5,
      'averagePackagingRating': 4.6,
      'overallRating': 4.8,
      'totalReviews': 128,
    });
    expect(s.averageDelivery, 4.7);
    expect(s.averageCommunication, 5.0);
    expect(s.averagePackaging, 4.6);
    expect(s.overall, 4.8);
    expect(s.totalReviews, 128);
    expect(s.hasReviews, isTrue);
  });

  test('StoreScore with no reviews and null fields', () {
    final s = StoreScore.fromJson({'storeId': 2, 'totalReviews': 0});
    expect(s.overall, 0);
    expect(s.hasReviews, isFalse);
  });

  test('StoreReview.fromJson reads DtoStoreReview', () {
    final r = StoreReview.fromJson({
      'id': 5,
      'createdAt': '2026-01-02T09:59:30',
      'updatedAt': '2026-01-02T09:59:30',
      'storeId': 2,
      'userId': 7,
      'userEmail': 'f***@gmail.com',
      'deliveryRating': 5,
      'communicationRating': 4,
      'packagingRating': 3,
      'averageRating': 4.0,
      'commentText': 'Fast',
    });
    expect(r.userEmail, 'f***@gmail.com');
    expect(r.deliveryRating, 5);
    expect(r.communicationRating, 4);
    expect(r.packagingRating, 3);
    expect(r.averageRating, 4.0);
    expect(r.commentText, 'Fast');
    expect(r.createdAt, DateTime(2026, 1, 2, 9, 59, 30));
  });

  test('StoreReview tolerates a missing comment and email', () {
    final r = StoreReview.fromJson({
      'id': 5,
      'deliveryRating': 5,
      'communicationRating': 5,
      'packagingRating': 5,
      'averageRating': 5,
    });
    expect(r.commentText, isNull);
    expect(r.userEmail, '');
  });
}
