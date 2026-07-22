import '../config/app_config.dart';

class Endpoints {
  static String get baseUrl => AppConfig.baseUrl;

  // Auth - mobile
  static const String mobileLogin = '/api/auth/mobile/login';
  static const String mobileRefresh = '/api/auth/mobile/refresh';
  static const String mobileLogout = '/api/auth/mobile/logout';
  static const String mobileVerifyTotp = '/api/auth/mobile/verify-totp';
  static const String register = '/api/auth/register';
  static const String forgotPassword = '/api/auth/forgot-password';
  static const String resetPassword = '/api/auth/reset-password';

  // Products
  static const String products = '/api/products';
  static String productDetail(int id) => '/api/products/$id';

  // Categories
  static const String categories = '/api/categories';

  // Cart
  static const String cart = '/api/cart';
  static const String cartAdd = '/api/cart/add';
  static const String cartUpdate = '/api/cart/update';
  static String cartRemove(int itemId) => '/api/cart/item/$itemId';
  static const String cartClear = '/api/cart/clear';
  static const String couponApply = '/api/coupons/apply';
  static const String couponRemove = '/api/coupons/remove';

  // Orders
  static const String orders = '/api/orders';
  static String orderDetail(int id) => '/api/orders/$id';
  static const String createOrder = '/api/orders/create';

  // Payments
  static const String paymentIntent = '/api/payments/payment-intent';

  // Addresses
  static const String addresses = '/api/addresses';

  // Shipment tracking (public)
  static String tracking(String trackingNumber) => '/api/shipments/track/$trackingNumber';

  // Store
  static const String stores = '/api/stores';
  static String storeDetail(int id) => '/api/stores/$id';
  static String storeProducts(int id) => '/api/products?storeId=$id';
}
