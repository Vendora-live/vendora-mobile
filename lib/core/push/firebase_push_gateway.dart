import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'push_gateway.dart';

/// Firebase Cloud Messaging. Android shows the messages by itself while the
/// app is not in front; in front nothing is shown, `LiveUpdates` does that.
class FirebasePushGateway implements PushGateway {
  FirebasePushGateway._();

  /// Reads `android/app/google-services.json`.
  static Future<FirebasePushGateway> start() async {
    await Firebase.initializeApp();
    return FirebasePushGateway._();
  }

  final _firebase = FirebaseMessaging.instance;

  @override
  Stream<String> get registered => _firebase.onRegistered;

  @override
  Stream<Map<String, dynamic>> get tapped async* {
    final first = await _firebase.getInitialMessage();
    if (first != null) yield first.data;
    yield* FirebaseMessaging.onMessageOpenedApp.map((m) => m.data);
  }

  @override
  Future<void> register() => _firebase.register();

  @override
  Future<void> unregister() => _firebase.unregister();

  @override
  Future<PushPermission> permission() async =>
      _read(await _firebase.getNotificationSettings());

  @override
  Future<bool> askPermission() async =>
      _read(await _firebase.requestPermission()) == PushPermission.granted;

  static PushPermission _read(NotificationSettings s) =>
      switch (s.authorizationStatus) {
        AuthorizationStatus.authorized ||
        AuthorizationStatus.provisional => PushPermission.granted,
        AuthorizationStatus.notDetermined => PushPermission.notAsked,
        _ => PushPermission.denied,
      };
}
