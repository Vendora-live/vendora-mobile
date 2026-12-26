import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/push/push_gateway.dart';
import '../../../core/services/notification_service.dart';
import '../providers/auth_provider.dart';

const pushWantedKey = 'settings.push';

class PushState {
  const PushState({
    this.available = false,
    this.wanted = true,
    this.allowed = false,
  });

  /// False where push does not exist: nothing is shown then.
  final bool available;

  /// The user's choice on this phone.
  final bool wanted;

  /// Android's permission.
  final bool allowed;

  bool get isOn => available && wanted && allowed;

  PushState copyWith({bool? wanted, bool? allowed}) => PushState(
    available: available,
    wanted: wanted ?? this.wanted,
    allowed: allowed ?? this.allowed,
  );
}

/// Push messages on this phone. It is registered only while somebody is signed
/// in and wants them, so a signed-out phone stays silent.
class PushNotifier extends Notifier<PushState> {
  PushGateway? _gateway;
  String? _phone;
  String _language = 'en';

  /// What the backend knows about this phone.
  ({int userId, String phone, String language})? _reported;
  Future<void> _leaving = Future.value();
  late Future<void> _ready;

  NotificationService get _service => ref.read(notificationServiceProvider);

  @override
  PushState build() {
    final gateway = _gateway = ref.watch(pushGatewayProvider);
    if (gateway == null) return const PushState();
    final ids = gateway.registered.listen((id) {
      _phone = id;
      _report();
    });
    ref.onDispose(ids.cancel);
    ref.read(authProvider.notifier).beforeSignOut = _leave;
    _ready = _load();
    ref.listen(authProvider.select((u) => u?.userId), (_, _) => refresh());
    unawaited(refresh());
    return const PushState(available: true);
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    state = state.copyWith(wanted: prefs.getBool(pushWantedKey) ?? true);
  }

  /// At start, after signing in and when the app comes back to the front: the
  /// permission may have changed, or the phone may have been offline before.
  Future<void> refresh() async {
    final gateway = _gateway;
    if (gateway == null) return;
    await _quietly(() async {
      await _ready;
      final permission = await gateway.permission();
      state = state.copyWith(allowed: permission == PushPermission.granted);
    });
    await _join();
  }

  void setLanguage(String code) {
    if (code == _language) return;
    _language = code;
    _report();
  }

  /// The switch in the profile. False: Android does not allow it and only its
  /// settings can change that.
  Future<bool> setWanted(bool wanted) async {
    final gateway = _gateway!;
    state = state.copyWith(wanted: wanted);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(pushWantedKey, wanted);
    if (!wanted) {
      await _leave();
      return true;
    }
    state = state.copyWith(allowed: await gateway.askPermission());
    await _join();
    return state.allowed;
  }

  /// Asked when the user has something to wait for, and only once.
  Future<void> askAfterOrder() => _quietly(() async {
    final gateway = _gateway;
    if (gateway == null) return;
    await _ready;
    if (!state.wanted) return;
    if (await gateway.permission() != PushPermission.notAsked) return;
    state = state.copyWith(allowed: await gateway.askPermission());
  });

  Future<void> _join() => _quietly(() async {
    await _leaving;
    if (ref.read(authProvider) == null || !state.wanted) return;
    // Answers on `registered`.
    if (_reported == null) await _gateway!.register();
  });

  Future<void> _report() => _quietly(() async {
    final user = ref.read(authProvider);
    final phone = _phone;
    if (user == null || phone == null || !state.wanted) return;
    final now = (userId: user.userId, phone: phone, language: _language);
    if (now == _reported) return;
    await _service.registerPhone(phone, now.language);
    _reported = now;
  });

  /// Tells the backend (needs the user's session) and Firebase: when one of
  /// them cannot be reached, the other one is enough to keep the phone silent.
  Future<void> _leave() async {
    final phone = _phone;
    _phone = null;
    _reported = null;
    _leaving = _quietly(
      () => _gateway!.unregister().timeout(const Duration(seconds: 10)),
    );
    if (phone == null) return;
    await _quietly(
      () => _service
          .unregisterPhone(phone)
          .timeout(const Duration(seconds: 3)), // signing out must not hang
    );
  }

  /// Push is an extra: without it everything else must go on working.
  static Future<void> _quietly(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('Push: ${e.runtimeType}');
    }
  }
}

final pushProvider = NotifierProvider<PushNotifier, PushState>(
  PushNotifier.new,
);
