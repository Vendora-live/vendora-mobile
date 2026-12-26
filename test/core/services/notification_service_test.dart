import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http_mock_adapter/http_mock_adapter.dart';
import 'package:vendora_mobile/core/services/notification_service.dart';

/// Answers with a body the test feeds by hand, like an open SSE connection.
class _StreamAdapter implements HttpClientAdapter {
  final body = StreamController<Uint8List>();
  RequestOptions? request;
  bool cancelled = false;
  int status = 200;

  void send(String text) => body.add(Uint8List.fromList(utf8.encode(text)));

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    request = options;
    unawaited(cancelFuture?.then((_) => cancelled = true));
    return ResponseBody(body.stream, status);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  group('requests', () {
    late DioAdapter adapter;
    late NotificationService service;

    setUp(() {
      final dio = Dio(BaseOptions(baseUrl: 'http://test'));
      adapter = DioAdapter(dio: dio);
      service = NotificationService(dio);
    });

    test(
      'registerPhone -> PUT, unregisterPhone -> DELETE /api/devices',
      () async {
        adapter
          ..onPut(
            '/api/devices',
            (s) => s.reply(200, {}),
            data: {'installationId': 'abc', 'language': 'tr'},
          )
          ..onDelete('/api/devices/abc', (s) => s.reply(200, {}));
        await service.registerPhone('abc', 'tr');
        await service.unregisterPhone('abc');
      },
    );

    test('getPage -> GET /api/notifications', () async {
      adapter.onGet(
        '/api/notifications',
        (s) => s.reply(200, {
          'payload': {
            'content': [
              {
                'id': 3,
                'type': 'ORDER_SHIPPED',
                'orderId': 5,
                'createdAt': '2026-12-26T10:00:00Z',
              },
            ],
            'pageNumber': 1,
            'pageSize': 20,
            'totalElement': 21,
          },
        }),
        queryParameters: {'pageNumber': 1, 'pageSize': 20},
      );
      final page = await service.getPage(page: 1);
      expect(page.content.single.id, 3);
      expect(page.totalPages, 2);
    });

    test('unreadCount -> GET /api/notifications/unread-count', () async {
      adapter.onGet(
        '/api/notifications/unread-count',
        (s) => s.reply(200, {'payload': 4}),
      );
      expect(await service.unreadCount(), 4);
    });

    test('markRead and markAllRead -> PUT', () async {
      adapter
        ..onPut('/api/notifications/9/read', (s) => s.reply(200, {}))
        ..onPut('/api/notifications/read-all', (s) => s.reply(200, {}));
      await service.markRead(9);
      await service.markAllRead();
    });
  });

  group('live', () {
    late _StreamAdapter adapter;
    late NotificationService service;

    setUp(() {
      adapter = _StreamAdapter();
      service = NotificationService(
        Dio(
          BaseOptions(
            baseUrl: 'http://test',
            receiveTimeout: const Duration(seconds: 15),
          ),
        )..httpClientAdapter = adapter,
      );
    });

    test(
      'reports the open connection, then events, however they are cut',
      () async {
        final events = <LiveEvent>[];
        final sub = service.live().listen(events.add);
        adapter.send(':connected\n\n');
        await pumpEventQueue();
        expect(events.single.name, 'connected');

        adapter.send('event:notification\nda');
        adapter.send('ta:{"id":3,"type":"ORDER_');
        adapter.send('SHIPPED"}\n');
        await pumpEventQueue();
        expect(events, hasLength(1));
        adapter.send(
          '\n:ping\n\nevent: notifications-read\r\ndata: {}\r\n\r\n',
        );
        await pumpEventQueue();

        expect(events.map((e) => e.name), [
          'connected',
          'notification',
          'notifications-read',
        ]);
        expect(events[1].data, {'id': 3, 'type': 'ORDER_SHIPPED'});
        await sub.cancel();
      },
    );

    test('waits longer than the 25 s between two pings', () async {
      final sub = service.live().listen((_) {});
      await pumpEventQueue();
      expect(adapter.request!.path, '/api/notifications/stream');
      expect(adapter.request!.receiveTimeout, const Duration(seconds: 60));
      await sub.cancel();
    });

    test('cancelling closes the connection at once', () async {
      final sub = service.live().listen((_) {});
      await pumpEventQueue();
      await sub.cancel();
      await pumpEventQueue();
      expect(adapter.cancelled, isTrue);
    });

    test('ends when the server ends it, fails when it is refused', () async {
      var done = false;
      service.live().listen((_) {}, onDone: () => done = true);
      await pumpEventQueue();
      await adapter.body.close();
      await pumpEventQueue();
      expect(done, isTrue);

      final refused = _StreamAdapter()..status = 503;
      final other = NotificationService(
        Dio(BaseOptions(baseUrl: 'http://test'))..httpClientAdapter = refused,
      );
      await expectLater(other.live(), emitsError(isA<DioException>()));
    });
  });
}
