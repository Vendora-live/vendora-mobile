import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/app_notification.dart';
import 'package:vendora_mobile/core/services/notification_service.dart';
import 'package:vendora_mobile/features/shared/notifications/notifications_provider.dart';
import 'package:vendora_mobile/features/shared/providers/auth_provider.dart';

import '../../../support/signed_in.dart';
import 'notification_support.dart';

void main() {
  late MockNotificationService service;
  late ProviderContainer container;

  setUp(() async {
    service = MockNotificationService();
    container = ProviderContainer(
      overrides: [
        ...signedInOverrides(),
        notificationServiceProvider.overrideWithValue(service),
      ],
    );
    addTearDown(container.dispose);
    await container.read(authInitProvider.future);
  });

  NotificationsNotifier notifier() =>
      container.read(notificationsProvider.notifier);
  NotificationsState state() => container.read(notificationsProvider);
  List<int> ids() => state().page!.items.map((n) => n.id).toList();

  test('refresh asks only for the counter until the list was opened', () async {
    stub(service, items: [notice(1)], unread: 3);
    await notifier().refresh();
    expect(state().unread, 3);
    verifyNever(() => service.getPage(page: any(named: 'page')));

    await notifier().load();
    await notifier().refresh();
    expect(ids(), [1]);
    verify(() => service.getPage(page: 0)).called(2);
  });

  test('a live entry goes on top once and raises the counter', () async {
    stub(service, items: [notice(1)], unread: 1);
    await notifier().load();
    await notifier().refresh();
    expect(notifier().receive(notice(2)), isTrue);
    expect(notifier().receive(notice(2)), isFalse);
    expect(ids(), [2, 1]);
    expect(state().unread, 2);
  });

  test('reading is shown at once and only sent once', () async {
    stub(service, items: [notice(1)], unread: 1);
    await notifier().load();
    await notifier().refresh();
    final sending = notifier().markRead(state().page!.items.single);
    expect(state().unread, 0);
    expect(state().page!.items.single.isRead, isTrue);
    await sending;
    await notifier().markRead(state().page!.items.single);
    verify(() => service.markRead(1)).called(1);
  });

  test('a refused "read" brings the real state back', () async {
    stub(service, items: [notice(1)], unread: 1);
    await notifier().load();
    await notifier().refresh();
    when(() => service.markAllRead()).thenThrow(Exception('offline'));
    await notifier().markAllRead();
    expect(state().unread, 1);
    expect(state().page!.items.single.isRead, isFalse);
  });

  test('older entries are added below without repeating any', () async {
    stub(service, items: [notice(3), notice(2)], totalPages: 2);
    when(
      () => service.getPage(page: 1),
    ).thenAnswer((_) async => pageOf([notice(2), notice(1)], totalPages: 2));
    await notifier().load();
    await notifier().loadMore();
    expect(ids(), [3, 2, 1]);
    expect(state().page!.hasMore, isFalse);
  });

  test('the first load shows its error; a later one keeps the list', () async {
    stub(service);
    when(() => service.getPage(page: 0)).thenThrow(Exception('offline'));
    await notifier().load();
    expect(state().error, isNotNull);
    stub(service, items: [notice(1)]);
    await notifier().load();
    expect(state().error, isNull);
    when(() => service.getPage(page: 0)).thenThrow(Exception('offline'));
    await notifier().load();
    expect(ids(), [1]);
    expect(state().error, isNull);
  });

  test(
    'signing out forgets everything, also an answer still on its way',
    () async {
      stub(service, unread: 5);
      await notifier().refresh();
      final late = Completer<PageableResponse<AppNotification>>();
      when(() => service.getPage(page: 0)).thenAnswer((_) => late.future);
      final loading = notifier().load();
      container.read(authProvider.notifier).clearSession();
      expect(state().unread, 0);
      late.complete(pageOf([notice(1)]));
      await loading;
      expect(state().page, isNull);
    },
  );
}
