import 'dart:async';
import 'package:vendora_mobile/core/push/push_gateway.dart';

/// Firebase as the app sees it; answers every register with [id].
class FakePushGateway implements PushGateway {
  final _registered = StreamController<String>.broadcast();
  final _tapped = StreamController<Map<String, dynamic>>();

  String id = 'phone-1';
  PushPermission current = PushPermission.notAsked;

  /// What the user answers when asked.
  bool answer = true;
  int asked = 0;
  bool isRegistered = false;
  bool offline = false;

  void tap(Map<String, dynamic> data) => _tapped.add(data);

  @override
  Stream<String> get registered => _registered.stream;

  @override
  Stream<Map<String, dynamic>> get tapped => _tapped.stream;

  @override
  Future<void> register() async {
    if (offline) throw StateError('offline');
    isRegistered = true;
    _registered.add(id);
  }

  @override
  Future<void> unregister() async {
    if (offline) throw StateError('offline');
    isRegistered = false;
  }

  @override
  Future<PushPermission> permission() async => current;

  @override
  Future<bool> askPermission() async {
    asked++;
    current = answer ? PushPermission.granted : PushPermission.denied;
    return answer;
  }
}
