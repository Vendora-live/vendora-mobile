import '../config/app_config.dart';

class Endpoints {
  static String get baseUrl => AppConfig.baseUrl;

  // Auth - mobile
  static const String mobileLogin = '/api/auth/mobile/login';
  static const String mobileRefresh = '/api/auth/mobile/refresh';
  static const String mobileLogout = '/api/auth/mobile/logout';
  static const String mobileVerifyTotp = '/api/auth/mobile/verify-totp';
  static const String mobileGoogle = '/api/auth/mobile/google';
  static const String mobileWebHandoff = '/api/auth/mobile/web-handoff';
  static const String register = '/api/auth/register';
  static const String forgotPassword = '/api/auth/forgot-password';
  static const String resetPassword = '/api/auth/reset-password';
  static const String verifyEmail = '/api/auth/verify-email';
  // Added by Phase 3 BE-2.
  static const String resendVerification = '/api/auth/resend-verification';

  // Two-factor (RestUserControllerImpl, /api/users/2fa)
  static const String twoFactorStatus = '/api/users/2fa/status';
  static const String twoFactorSetup = '/api/users/2fa/setup';
  static const String twoFactorEnable = '/api/users/2fa/enable';
  static const String twoFactorRecoveryCodes = '/api/users/2fa/recovery-codes';
  static const String twoFactorDisable = '/api/users/2fa/disable';

  // Products
  static const String products = '/api/products';
  static String productDetail(int id) => '/api/products/$id';

  // Categories
  static const String categories = '/api/categories';

  // Cart
  // Cart (backend: RestCartControllerImpl, /api/carts)
  static const String cart = '/api/carts/my-cart';
  static const String cartAdd = '/api/carts/add-item';
  static String cartItemQuantity(int itemId, int quantity) =>
      '/api/carts/items/$itemId/quantity/$quantity';
  static String cartRemove(int itemId) => '/api/carts/items/$itemId';
  static const String cartClear = '/api/carts/clear';
  static const String couponApply = '/api/coupons/apply';
  static const String couponRemove = '/api/coupons/remove';

  // Orders
  static const String orders = '/api/orders/my-orders';
  static String orderDetail(int id) => '/api/orders/$id';
  static const String createOrder = '/api/orders/create';

  // Payments
  static const String paymentMethods = '/api/payments/methods';
  static const String createPayment = '/api/payments/create';
  static const String paymentIntent = '/api/payments/payment-intent';

  // Customer profile (RestCustomerProfileControllerImpl)
  static const String myProfile = '/api/customer-profiles/my-profile';
  static const String updateMyProfile =
      '/api/customer-profiles/my-profile/update';

  // Addresses
  static const String addresses = '/api/addresses';
  static const String myAddresses = '/api/addresses/my-addresses';
  static String addressDetail(int id) => '/api/addresses/$id';

  // Shipments (track: public slim DTO after Phase 3 BE-1; order: owner only)
  static String tracking(String trackingNumber) =>
      '/api/shipments/track/$trackingNumber';
  static String shipmentByOrder(int subOrderId) =>
      '/api/shipments/order/$subOrderId';

  // Store
  static const String stores = '/api/stores';
  static String storeDetail(int id) => '/api/stores/$id';
  static String storeProducts(int id) => '/api/products/store/$id';

  // Store reviews (RestStoreReviewControllerImpl)
  static const String storeReviewCreate = '/api/store-reviews';
  static String storeReviews(int storeId) =>
      '/api/store-reviews/store/$storeId';
  static String storeScore(int storeId) =>
      '/api/store-reviews/store/$storeId/score';
  static const String myStoreReviews = '/api/store-reviews/my';

  // Wishlist (RestWishlistControllerImpl)
  static const String wishlist = '/api/wishlists';
  static String wishlistByProduct(int productId) =>
      '/api/wishlists/by-product/$productId';
  static const String myWishlist = '/api/wishlists/my-items';
  static const String myWishlistIds = '/api/wishlists/my-product-ids';

  // Product reviews (RestReviewControllerImpl)
  static const String reviews = '/api/reviews';
  static String productReviews(int productId) =>
      '/api/reviews/product/$productId';
  static const String myReviews = '/api/reviews/my-reviews';
  static String reviewUpdate(int reviewId) => '/api/reviews/$reviewId';
  static String myReviewDelete(int reviewId) =>
      '/api/reviews/my-reviews/$reviewId';

  // Product Q&A (RestProductQuestionControllerImpl)
  static const String questions = '/api/questions';
  static String productQuestions(int productId) =>
      '/api/questions/product/$productId';

  // Refunds (RestRefundControllerImpl)
  static const String refunds = '/api/refunds';
  static const String myRefunds = '/api/refunds/my-requests';

  // Notifications (RestNotificationControllerImpl)
  static const String notifications = '/api/notifications';
  static const String notificationsUnreadCount =
      '/api/notifications/unread-count';
  static const String notificationsReadAll = '/api/notifications/read-all';
  static const String notificationsStream = '/api/notifications/stream';
  static String notificationRead(int id) => '/api/notifications/$id/read';
  static const String devices = '/api/devices';
  static String device(String id) => '/api/devices/$id';

  // Seller (Phase 4)
  static String storeSummary(int storeId) => '/api/stores/$storeId/summary';
  static String storeOrders(int storeId) => '/api/orders/store/$storeId';
  static const String shipmentInitialize = '/api/shipments/initialize';
  static String storeRefunds(int storeId) => '/api/refunds/store/$storeId';
  static String refundApprove(int id) => '/api/refunds/$id/approve';
  static String refundReject(int id) => '/api/refunds/$id/reject';
  static String storeQuestions(int storeId) => '/api/questions/store/$storeId';
  static String storePendingQuestions(int storeId) =>
      '/api/questions/store/$storeId/pending';
  static String questionAnswer(int id) => '/api/questions/$id/answer';
  static String storeProductReviews(int storeId) =>
      '/api/reviews/corporate/$storeId/my-reviews';
}
