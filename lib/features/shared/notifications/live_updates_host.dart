import 'dart:async';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/app_notification.dart';
import '../../../core/router/app_router.dart';
import '../providers/auth_provider.dart';
import 'live_updates.dart';
import 'notification_views.dart';
import 'open_notification.dart';

/// Around the whole app: connected to [LiveUpdates] while somebody is signed
/// in and the app is in front. New entries show a short bar at the bottom.
class LiveUpdatesHost extends ConsumerStatefulWidget {
  const LiveUpdatesHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<LiveUpdatesHost> createState() => _LiveUpdatesHostState();
}

class _LiveUpdatesHostState extends ConsumerState<LiveUpdatesHost> {
  late final LiveUpdates _live = ref.read(liveUpdatesProvider);
  late final AppLifecycleListener _lifecycle;
  late final StreamSubscription<AppNotification> _received;
  bool _inFront = true;

  @override
  void initState() {
    super.initState();
    _received = _live.received.listen(_announce);
    _lifecycle = AppLifecycleListener(
      onResume: () => _update(inFront: true),
      onPause: () => _update(inFront: false),
    );
    ref.listenManual(authProvider.select((u) => u?.userId), (_, _) {
      _live.stop(); // another user needs another connection
      _update(inFront: _inFront);
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _live.stop();
    _received.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  void _update({required bool inFront}) {
    _inFront = inFront;
    if (inFront && ref.read(authProvider) != null) {
      _live.start();
    } else {
      _live.stop();
    }
  }

  void _announce(AppNotification n) {
    final location = notificationView(n).location;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(notificationTitleKey(n).tr()),
          action: location == null
              ? null
              : SnackBarAction(
                  label: 'notifications.open'.tr(),
                  onPressed: () => openNotification(
                    ref,
                    ref.read(routerProvider),
                    n,
                    location,
                  ),
                ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
