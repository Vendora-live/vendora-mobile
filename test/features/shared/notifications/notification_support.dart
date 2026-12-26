import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/app_notification.dart';
import 'package:vendora_mobile/core/services/notification_service.dart';

class MockNotificationService extends Mock implements NotificationService {}

AppNotification notice(
  int id, {
  NotificationType type = NotificationType.orderShipped,
  bool read = false,
  int? orderId = 871,
  int? productId,
  DateTime? createdAt,
}) => AppNotification(
  id: id,
  type: type,
  orderId: orderId,
  productId: productId,
  createdAt: createdAt ?? DateTime.now(),
  readAt: read ? DateTime.now() : null,
);

Map<String, dynamic> noticeJson(int id, String type) => {
  'id': id,
  'type': type,
  'orderId': 871,
  'createdAt': '2026-12-26T10:00:00Z',
};

PageableResponse<AppNotification> pageOf(
  List<AppNotification> items, {
  int totalPages = 1,
}) => PageableResponse(
  content: items,
  totalPages: totalPages,
  totalElements: items.length,
  pageNumber: 0,
);

void stub(
  MockNotificationService service, {
  List<AppNotification> items = const [],
  int unread = 0,
  int totalPages = 1,
}) {
  when(
    () => service.getPage(page: 0),
  ).thenAnswer((_) async => pageOf(items, totalPages: totalPages));
  when(() => service.unreadCount()).thenAnswer((_) async => unread);
  when(() => service.markRead(any())).thenAnswer((_) async {});
  when(() => service.markAllRead()).thenAnswer((_) async {});
}
