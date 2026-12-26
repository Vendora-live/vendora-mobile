import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/models/app_notification.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../../core/utils/image_url.dart';
import '../providers/paged_list_notifier.dart';
import '../widgets/app_button.dart';
import '../widgets/app_image.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_retry_view.dart';
import '../widgets/paged_footer.dart';
import '../widgets/price_text.dart';
import '../widgets/skeleton.dart';
import 'notification_views.dart';
import 'notifications_provider.dart';
import 'open_notification.dart';

/// The bell's list, for buyers and sellers. Opening it reads nothing: an entry
/// is read when it is tapped, or all of them with the button on top.
class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  NotificationsNotifier get _notifier =>
      ref.read(notificationsProvider.notifier);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _notifier.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(notificationsProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text('notifications.title'.tr()),
        actions: [
          if (state.unread > 0)
            TextButton(
              key: const Key('notifications-read-all'),
              onPressed: _notifier.markAllRead,
              child: Text('notifications.readAll'.tr()),
            ),
        ],
      ),
      body: switch (state) {
        NotificationsState(page: final page?) => RefreshIndicator(
          color: context.tokens.primary,
          onRefresh: _notifier.refresh,
          child: page.items.isEmpty ? const _Empty() : _list(page),
        ),
        NotificationsState(error: final error?) => ErrorRetryView(
          error: error,
          onRetry: _notifier.load,
        ),
        _ => ListView.separated(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(VendoraTokens.screenPadding),
          itemCount: 6,
          separatorBuilder: (_, _) =>
              const SizedBox(height: VendoraTokens.gridGap),
          itemBuilder: (_, _) => const Skeleton(shape: SkeletonShape.listTile),
        ),
      },
    );
  }

  Widget _list(PagedState<AppNotification> page) => ListView.separated(
    physics: const AlwaysScrollableScrollPhysics(),
    padding: const EdgeInsets.all(VendoraTokens.screenPadding),
    itemCount: page.items.length + (page.hasMore ? 1 : 0),
    separatorBuilder: (_, _) => const SizedBox(height: VendoraTokens.gridGap),
    itemBuilder: (context, i) => i == page.items.length
        ? PagedFooter(
            key: ValueKey((page.nextPage, page.loadMoreError)),
            hasError: page.loadMoreError != null,
            onLoadMore: _notifier.loadMore,
          )
        : _Row(page.items[i]),
  );
}

class _Empty extends StatelessWidget {
  const _Empty();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    // Scrollable, so pull-to-refresh works on the empty list too.
    builder: (context, constraints) => SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: constraints.maxHeight),
        child: EmptyState(
          icon: Icons.notifications_none_rounded,
          title: 'notifications.empty'.tr(),
          message: 'notifications.emptyHint'.tr(),
        ),
      ),
    ),
  );
}

class _Row extends ConsumerWidget {
  const _Row(this.n);

  final AppNotification n;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final view = notificationView(n);
    final action = view.action;
    final radius = BorderRadius.circular(t.radiusCard);
    void open(String? location) =>
        openNotification(ref, GoRouter.of(context), n, location);

    return Material(
      color: n.isRead ? t.bg : t.card,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: t.line),
      ),
      child: InkWell(
        key: Key('notification-${n.id}'),
        borderRadius: radius,
        onTap: () => open(view.location),
        child: Padding(
          padding: const EdgeInsets.all(VendoraTokens.s12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Opacity(opacity: n.isRead ? 0.6 : 1, child: _icon(t, view)),
              const SizedBox(width: VendoraTokens.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      notificationTitleKey(n).tr(),
                      style: tt.titleSmall!.copyWith(
                        fontWeight: n.isRead
                            ? FontWeight.w400
                            : FontWeight.w800,
                        color: n.isRead ? t.muted : t.fg,
                      ),
                    ),
                    if (n.type != NotificationType.unknown) ...[
                      const SizedBox(height: VendoraTokens.s4),
                      Text(
                        'notifications.${n.type.apiName}.body'.tr(
                          namedArgs: {
                            'orderId': '${n.orderId}',
                            'productName': n.productName ?? '',
                            'amount': formatPrice(context, n.amount ?? 0),
                            'oldPrice': formatPrice(context, n.oldPrice ?? 0),
                            'newPrice': formatPrice(context, n.newPrice ?? 0),
                          },
                        ),
                        style: tt.bodySmall!.copyWith(color: t.muted),
                      ),
                    ],
                    const SizedBox(height: VendoraTokens.s4),
                    Text(
                      _when(context, n.createdAt),
                      style: tt.labelSmall!.copyWith(color: t.muted),
                    ),
                    if (action != null) ...[
                      const SizedBox(height: VendoraTokens.s8),
                      AppButton(
                        key: Key('notification-action-${n.id}'),
                        label: action.label.tr(),
                        icon: Icons.star_outline_rounded,
                        variant: AppButtonVariant.secondary,
                        onPressed: () => open(action.location),
                      ),
                    ],
                  ],
                ),
              ),
              if (!n.isRead)
                Padding(
                  padding: const EdgeInsets.only(
                    left: VendoraTokens.s8,
                    top: VendoraTokens.s6,
                  ),
                  child: Semantics(
                    label: 'notifications.unread'.tr(),
                    child: DecoratedBox(
                      key: Key('notification-dot-${n.id}'),
                      decoration: BoxDecoration(
                        color: t.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const SizedBox.square(dimension: 8),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _icon(VendoraTokens t, NotificationView view) => ClipRRect(
    borderRadius: BorderRadius.circular(t.radiusInput),
    child: n.imageUrl != null
        ? AppImage(
            source: resolveImageUrl(n.imageUrl),
            width: t.minTouch,
            height: t.minTouch,
          )
        : ColoredBox(
            color: t.soft,
            child: SizedBox.square(
              dimension: t.minTouch,
              child: Icon(view.icon, color: t.softFg),
            ),
          ),
  );
}

/// "5 min ago"; a plain date once it is more than a week old.
String _when(BuildContext context, DateTime time) {
  final ago = DateTime.now().difference(time);
  if (ago.inMinutes < 1) return 'notifications.time.now'.tr();
  if (ago.inHours < 1) {
    return 'notifications.time.minutes'.tr(args: ['${ago.inMinutes}']);
  }
  if (ago.inDays < 1) {
    return 'notifications.time.hours'.tr(args: ['${ago.inHours}']);
  }
  if (ago.inDays < 7) {
    return 'notifications.time.days'.tr(args: ['${ago.inDays}']);
  }
  final locale = Localizations.maybeLocaleOf(context)?.toString() ?? 'en';
  return DateFormat.yMMMd(locale).format(time.toLocal());
}
