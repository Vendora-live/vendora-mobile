import 'package:dio/dio.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/product.dart';
import 'package:vendora_mobile/core/models/store.dart';
import 'package:vendora_mobile/core/services/store_service.dart';

class MockStoreService extends Mock implements StoreService {}

PageableResponse<T> pageOf<T>(List<T> c, {int pages = 1}) => PageableResponse(
  content: c,
  totalPages: pages,
  totalElements: c.length,
  pageNumber: 0,
);

DioException netErr() => DioException(
  requestOptions: RequestOptions(path: '/x'),
  type: DioExceptionType.connectionError,
);

const teknoMarket = Store(id: 2, name: 'TeknoMarket', status: 'OPEN');
const modaAtolyesi = Store(id: 3, name: 'Moda Atölyesi', status: 'OPEN');

const teknoScore = StoreScore(
  averageDelivery: 4.7,
  averageCommunication: 4.5,
  averagePackaging: 4.6,
  overall: 4.6,
  totalReviews: 128,
);

const noScore = StoreScore();

Product product(int id) => Product(
  id: id,
  name: 'Product $id',
  unitPrice: 100.0 + id,
  stockQuantity: 5,
  storeId: 2,
  storeName: 'Acme',
  categoryName: 'Electronics',
);

StoreReview storeReview(
  int id, {
  String email = 'f***@gmail.com',
  String? comment = 'Arrived the next day.',
  int d = 5,
  int c = 4,
  int p = 3,
}) => StoreReview(
  id: id,
  userEmail: email,
  deliveryRating: d,
  communicationRating: c,
  packagingRating: p,
  averageRating: (d + c + p) / 3,
  commentText: comment,
  createdAt: DateTime(2026, 1, 2),
);

/// Stubs every endpoint with sensible data; tests override single calls.
void stubStoreService(
  MockStoreService s, {
  List<Store> stores = const [teknoMarket, modaAtolyesi],
  List<Product>? products,
  List<StoreReview>? reviews,
}) {
  when(
    () => s.getStores(page: any(named: 'page')),
  ).thenAnswer((_) async => pageOf(stores));
  when(() => s.getStore(2)).thenAnswer((_) async => teknoMarket);
  when(() => s.getScore(2)).thenAnswer((_) async => teknoScore);
  when(() => s.getScore(3)).thenAnswer((_) async => noScore);
  when(
    () => s.getStoreProducts(2, page: any(named: 'page')),
  ).thenAnswer((_) async => pageOf(products ?? [product(1), product(2)]));
  when(() => s.getReviews(2, page: any(named: 'page'))).thenAnswer(
    (_) async => pageOf(
      reviews ??
          [
            storeReview(1),
            storeReview(2, email: 'a***@outlook.com', comment: null),
          ],
    ),
  );
}
