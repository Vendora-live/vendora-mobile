import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/app_notification.dart';
import '../../../core/push/push_gateway.dart';
import '../../../core/router/app_router.dart';
import '../providers/auth_provider.dart';
import 'live_updates.dart';
import 'notification_views.dart';
import 'open_notification.dart';
import 'push_provider.dart';

/// Around the whole app: keeps this phone registered for push messages and
/// opens the page a tapped one is about.
class PushHost extends ConsumerStatefulWidget {
  const PushHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<PushHost> createState() => _PushHostState();
}

class _PushHostState extends ConsumerState<PushHost> {
  late final AppLifecycleListener _lifecycle;
  final List<StreamSubscription<Object>> _subscriptions = [];

  /// Tapped, but not opened yet: nobody is signed in.
  Map<String, dynamic>? _waiting;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () => ref.read(pushProvider.notifier).refresh(),
    );
    final gateway = ref.read(pushGatewayProvider);
    if (gateway == null) return;
    ref.listenManual(pushProvider, (_, _) {});
    _subscriptions
      ..add(gateway.tapped.listen(_tapped))
      // A seller's first order comes in instead of going out.
      ..add(
        ref.read(liveUpdatesProvider).received.listen((n) {
          if (n.type == NotificationType.newOrder) {
            ref.read(pushProvider.notifier).askAfterOrder();
          }
        }),
      );
    ref.listenManual(authProvider.select((u) => u?.userId), (_, user) {
      if (user != null) _openWaiting();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ref.read(pushGatewayProvider) == null) return;
    final language = Localizations.localeOf(context).languageCode;
    ref.read(pushProvider.notifier).setLanguage(language);
  }

  @override
  void dispose() {
    for (final s in _subscriptions) {
      s.cancel();
    }
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _tapped(Map<String, dynamic> data) async {
    _waiting = data;
    await ref.read(authInitProvider.future);
    if (!mounted) return;
    if (ref.read(authProvider) == null) {
      ref.read(routerProvider).go('/login');
    } else {
      _openWaiting();
    }
  }

  /// After the next frame: signing in goes to the home page first.
  void _openWaiting() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final data = _waiting;
      final user = ref.read(authProvider);
      if (data == null || user == null) return;
      _waiting = null;
      if (data['userId'] != '${user.userId}') return; // somebody else's
      final n = AppNotification.fromPush(data);
      openNotification(
        ref,
        ref.read(routerProvider),
        n,
        notificationView(n).location,
      );
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
