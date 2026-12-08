import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/api/endpoints.dart';

/// Locks the Phase 3 paths to the backend controllers
/// (read 2026-12-06, see plans/phase-3.md "Backend audit").
void main() {
  test('wishlist (RestWishlistControllerImpl)', () {
    expect(Endpoints.wishlist, '/api/wishlists');
    expect(Endpoints.wishlistByProduct(7), '/api/wishlists/by-product/7');
    expect(Endpoints.myWishlist, '/api/wishlists/my-items');
    expect(Endpoints.myWishlistIds, '/api/wishlists/my-product-ids');
  });

  test('product reviews (RestReviewControllerImpl)', () {
    expect(Endpoints.reviews, '/api/reviews');
    expect(Endpoints.productReviews(7), '/api/reviews/product/7');
    expect(Endpoints.myReviews, '/api/reviews/my-reviews');
    expect(Endpoints.reviewUpdate(3), '/api/reviews/3');
    expect(Endpoints.myReviewDelete(3), '/api/reviews/my-reviews/3');
  });

  test('questions (RestProductQuestionControllerImpl)', () {
    expect(Endpoints.questions, '/api/questions');
    expect(Endpoints.productQuestions(7), '/api/questions/product/7');
  });

  test('stores + store reviews', () {
    expect(Endpoints.stores, '/api/stores');
    expect(Endpoints.storeDetail(2), '/api/stores/2');
    expect(Endpoints.storeProducts(2), '/api/products/store/2');
    expect(Endpoints.storeReviewCreate, '/api/store-reviews');
    expect(Endpoints.storeReviews(2), '/api/store-reviews/store/2');
    expect(Endpoints.storeScore(2), '/api/store-reviews/store/2/score');
    expect(Endpoints.myStoreReviews, '/api/store-reviews/my');
  });

  test('refunds + shipments', () {
    expect(Endpoints.refunds, '/api/refunds');
    expect(Endpoints.myRefunds, '/api/refunds/my-requests');
    expect(Endpoints.shipmentByOrder(5), '/api/shipments/order/5');
    expect(Endpoints.tracking('FRK-1'), '/api/shipments/track/FRK-1');
  });

  test('coupons', () {
    expect(Endpoints.couponApply, '/api/coupons/apply');
    expect(Endpoints.couponRemove, '/api/coupons/remove');
  });

  test('auth links (resend-verification is added by BE-2)', () {
    expect(Endpoints.verifyEmail, '/api/auth/verify-email');
    expect(Endpoints.resetPassword, '/api/auth/reset-password');
    expect(Endpoints.resendVerification, '/api/auth/resend-verification');
  });
}
