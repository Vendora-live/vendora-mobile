import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/vendora_tokens.dart';
import 'notifications_provider.dart';

/// Bell with the number of unread entries; opens the list at [location].
class NotificationBell extends ConsumerWidget {
  const NotificationBell({super.key, required this.location});

  final String location;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final unread = ref.watch(notificationsProvider.select((s) => s.unread));
    return IconButton(
      key: const Key('notification-bell'),
      tooltip: 'notifications.title'.tr(),
      onPressed: () => context.push(location),
      icon: Badge(
        isLabelVisible: unread > 0,
        backgroundColor: t.hot,
        textColor: t.onHot,
        label: Text(unread > 9 ? '9+' : '$unread'),
        child: Icon(Icons.notifications_none_rounded, color: t.fg),
      ),
    );
  }
}
