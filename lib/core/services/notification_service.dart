import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../api/api_client.dart';
import '../api/app_exception.dart';
import '../api/endpoints.dart';
import '../models/api_response.dart';
import '../models/app_notification.dart';

final notificationServiceProvider = Provider<NotificationService>((ref) {
  return NotificationService(ref.watch(dioProvider));
});

/// One message of the live connection; `connected` means it was opened.
typedef LiveEvent = ({String name, Map<String, dynamic> data});

/// The server sends a ping every 25 s: silence for this long means the
/// connection is dead, even when the phone did not notice.
const _silenceLimit = Duration(seconds: 60);

class NotificationService {
  final Dio _dio;

  NotificationService(this._dio);

  Future<PageableResponse<AppNotification>> getPage({int page = 0}) async {
    final response = await _dio.get(
      Endpoints.notifications,
      queryParameters: {'pageNumber': page, 'pageSize': 20},
    );
    final payload = (response.data as Map<String, dynamic>)['payload'];
    if (payload is! Map<String, dynamic>) throw const UnknownException();
    return PageableResponse.fromJson(payload, AppNotification.fromJson);
  }

  Future<int> unreadCount() async {
    final response = await _dio.get(Endpoints.notificationsUnreadCount);
    final payload = (response.data as Map<String, dynamic>)['payload'];
    if (payload is! num) throw const UnknownException();
    return payload.toInt();
  }

  Future<void> markRead(int id) => _dio.put(Endpoints.notificationRead(id));

  Future<void> markAllRead() => _dio.put(Endpoints.notificationsReadAll);

  /// Push messages of the signed-in user also go to this phone.
  Future<void> registerPhone(String installationId, String language) =>
      _dio.put(
        Endpoints.devices,
        data: {'installationId': installationId, 'language': language},
      );

  Future<void> unregisterPhone(String installationId) =>
      _dio.delete(Endpoints.device(installationId));

  /// Server-sent events. Listening opens the connection, cancelling closes it;
  /// the stream ends or fails when the connection does.
  Stream<LiveEvent> live() {
    final cancel = CancelToken();
    late final StreamController<LiveEvent> out;
    StreamSubscription<String>? lines;

    Future<void> open() async {
      try {
        final response = await _dio.get<ResponseBody>(
          Endpoints.notificationsStream,
          cancelToken: cancel,
          options: Options(
            responseType: ResponseType.stream,
            receiveTimeout: _silenceLimit,
            headers: {'Accept': 'text/event-stream'},
          ),
        );
        if (cancel.isCancelled) return;
        out.add((name: 'connected', data: const {}));
        var name = '';
        var data = '';
        lines = response.data!.stream
            .cast<List<int>>()
            .transform(utf8.decoder)
            .transform(const LineSplitter())
            .listen(
              (line) {
                if (line.startsWith('event:')) {
                  name = line.substring(6).trim();
                } else if (line.startsWith('data:')) {
                  data += line.substring(5);
                } else if (line.isEmpty) {
                  if (name.isNotEmpty) {
                    out.add((
                      name: name,
                      data: jsonDecode(data) as Map<String, dynamic>,
                    ));
                  }
                  name = '';
                  data = '';
                }
              },
              onError: (Object e, StackTrace s) {
                out.addError(e, s);
                out.close();
              },
              onDone: out.close,
              cancelOnError: true,
            );
      } catch (e, s) {
        if (cancel.isCancelled) return;
        out.addError(e, s);
        unawaited(out.close());
      }
    }

    out = StreamController<LiveEvent>(
      onListen: open,
      onCancel: () {
        cancel.cancel();
        lines?.cancel();
      },
    );
    return out.stream;
  }
}
