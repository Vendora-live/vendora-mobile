import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/config/app_config.dart';
import '../../../core/models/store.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/store_service.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/notifications/push_switch.dart';
import '../../../core/utils/url_launcher_provider.dart';
import '../../individual/profile/settings_section.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/profile_provider.dart';
import '../../shared/sheets/edit_name_sheet.dart';
import '../../shared/security/two_factor_section.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/pressable.dart';
import '../../shared/widgets/staggered_entrance.dart';
import '../refunds/sheet_parts.dart';

final _accountStoreProvider = FutureProvider.autoDispose<Store>((ref) {
  final storeId = ref.watch(authProvider)!.storeId!;
  return ref.watch(storeServiceProvider).getStore(storeId);
});

final _accountScoreProvider = FutureProvider.autoDispose<StoreScore>((ref) {
  final storeId = ref.watch(authProvider)!.storeId!;
  return ref.watch(storeServiceProvider).getScore(storeId);
});

/// Seller "Account" tab: store card, shortcuts (refunds, questions, reviews),
/// language + theme, web panel link and log out.
class SellerAccountScreen extends ConsumerStatefulWidget {
  const SellerAccountScreen({super.key});

  @override
  ConsumerState<SellerAccountScreen> createState() =>
      _SellerAccountScreenState();
}

class _SellerAccountScreenState extends ConsumerState<SellerAccountScreen> {
  bool _openingWeb = false;

  /// Signed-in jump: a one-time code (60 s) opens the web panel already
  /// authenticated. If the code can't be created, open the plain login page.
  Future<void> _openWebPanel() async {
    if (_openingWeb) return;
    setState(() => _openingWeb = true);
    var url = '${AppConfig.webUrl}/login';
    try {
      final code = await ref.read(authServiceProvider).createWebHandoff();
      url = Uri.parse(
        '${AppConfig.webUrl}/auth/handoff',
      ).replace(queryParameters: {'code': code}).toString();
    } catch (_) {}
    var opened = false;
    try {
      opened = await ref.read(urlLauncherProvider)(Uri.parse(url));
    } catch (_) {}
    if (mounted) setState(() => _openingWeb = false);
    if (opened || !mounted) return;
    // Never copy the one-time code: copy the plain site address.
    await Clipboard.setData(const ClipboardData(text: AppConfig.webUrl));
    if (!mounted) return;
    showSellerSnack(context, 'seller.account.webCopied'.tr());
  }

  Future<void> _confirmLogout() async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (_) => const _LogoutSheet(),
    );
    if (ok == true) await ref.read(authProvider.notifier).logout();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authProvider);
    if (user == null) return const SizedBox.shrink();
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final store = ref.watch(_accountStoreProvider).valueOrNull;
    final score = ref.watch(_accountScoreProvider).valueOrNull;
    final fullName = ref.watch(myProfileProvider).valueOrNull?.fullName ?? '';

    Widget entrance(int i, Widget child) =>
        StaggeredEntrance(index: i, variant: StaggerVariant.list, child: child);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(
            VendoraTokens.screenPadding,
            VendoraTokens.s16,
            VendoraTokens.screenPadding,
            // room for the floating nav bar
            VendoraTokens.s32 + 60 + VendoraTokens.s24,
          ),
          children: [
            Text(
              'seller.account.title'.tr(),
              style: tt.headlineSmall!.copyWith(color: t.fg),
            ),
            const SizedBox(height: VendoraTokens.s16),
            entrance(
              0,
              _StoreCard(
                name: store?.name ?? 'seller.account.yourStore'.tr(),
                email: user.email,
                score: score,
              ),
            ),
            const SizedBox(height: VendoraTokens.s12),
            entrance(
              0,
              _Group(
                children: [
                  _Row(
                    key: const Key('seller.account.editName'),
                    icon: Icons.person_outline_rounded,
                    label: fullName.isNotEmpty ? fullName : user.email,
                    subtitle: 'profile.editName'.tr(),
                    onTap: () => showEditNameSheet(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: VendoraTokens.s20),
            _SectionLabel('seller.account.yourStore'.tr()),
            entrance(
              1,
              _Group(
                children: [
                  _Row(
                    icon: Icons.assignment_return_outlined,
                    label: 'seller.refunds.title'.tr(),
                    onTap: () => context.push('/seller/refunds'),
                  ),
                  _Row(
                    icon: Icons.chat_bubble_outline_rounded,
                    label: 'seller.questions.title'.tr(),
                    onTap: () => context.push('/seller/questions'),
                  ),
                  _Row(
                    icon: Icons.star_outline_rounded,
                    label: 'seller.reviews.title'.tr(),
                    onTap: () => context.push('/seller/reviews'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: VendoraTokens.s20),
            _SectionLabel('seller.account.settings'.tr()),
            entrance(2, const _SettingsCard()),
            const SizedBox(height: VendoraTokens.s12),
            entrance(2, const TwoFactorSection()),
            const SizedBox(height: VendoraTokens.s20),
            entrance(
              3,
              _Group(
                children: [
                  _Row(
                    icon: Icons.open_in_new_rounded,
                    label: 'seller.account.web'.tr(),
                    subtitle: 'seller.account.webSub'.tr(),
                    loading: _openingWeb,
                    loadingKey: const Key('seller.account.webLoading'),
                    onTap: _openWebPanel,
                  ),
                ],
              ),
            ),
            const SizedBox(height: VendoraTokens.s24),
            entrance(
              4,
              AppButton(
                key: const Key('account.logout'),
                label: 'seller.account.logout'.tr(),
                variant: AppButtonVariant.destructive,
                icon: Icons.logout_rounded,
                expanded: true,
                onPressed: _confirmLogout,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoreCard extends StatelessWidget {
  const _StoreCard({
    required this.name,
    required this.email,
    required this.score,
  });

  final String name;
  final String email;
  final StoreScore? score;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(VendoraTokens.s16),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(t.radiusCard),
        boxShadow: t.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: t.soft, shape: BoxShape.circle),
            child: Icon(Icons.storefront_rounded, color: t.softFg, size: 28),
          ),
          const SizedBox(width: VendoraTokens.s16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.titleMedium!.copyWith(color: t.fg),
                ),
                if (score != null) ...[
                  const SizedBox(height: VendoraTokens.s4),
                  Row(
                    children: [
                      Icon(Icons.star_rounded, size: 16, color: t.rating),
                      const SizedBox(width: VendoraTokens.s4),
                      Flexible(
                        child: Text(
                          '${score!.overall.toStringAsFixed(1)} · '
                          '${'seller.today.storeReviews'.tr(args: ['${score!.totalReviews}'])}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: tt.bodySmall!.copyWith(color: t.muted),
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: VendoraTokens.s4),
                Text(
                  email,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: tt.bodySmall!.copyWith(color: t.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SettingsCard extends ConsumerWidget {
  const _SettingsCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final lang = Localizations.maybeLocaleOf(context)?.languageCode ?? 'en';
    return Container(
      padding: const EdgeInsets.all(VendoraTokens.s16),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(t.radiusCard),
        boxShadow: t.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'seller.account.language'.tr(),
            style: tt.labelLarge!.copyWith(color: t.fg),
          ),
          const SizedBox(height: VendoraTokens.s8),
          SegmentedChoice<String>(
            keyPrefix: 'settings.language',
            value: lang,
            options: [
              ('tr', 'profile.langTurkish'.tr()),
              ('en', 'profile.langEnglish'.tr()),
            ],
            onChanged: (code) => context.setLocale(Locale(code)),
          ),
          const SizedBox(height: VendoraTokens.s16),
          Text(
            'seller.account.theme'.tr(),
            style: tt.labelLarge!.copyWith(color: t.fg),
          ),
          const SizedBox(height: VendoraTokens.s8),
          SegmentedChoice<ThemeMode>(
            keyPrefix: 'settings.theme',
            value: dark ? ThemeMode.dark : ThemeMode.light,
            keyOf: (m) => m.name,
            options: [
              (ThemeMode.light, 'seller.account.light'.tr()),
              (ThemeMode.dark, 'seller.account.dark'.tr()),
            ],
            onChanged: (m) => ref.read(themeModeProvider.notifier).set(m),
          ),
          const PushSwitch(),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(
      left: VendoraTokens.s4,
      bottom: VendoraTokens.s8,
    ),
    child: Text(
      text,
      style: Theme.of(
        context,
      ).textTheme.labelLarge!.copyWith(color: context.tokens.muted),
    ),
  );
}

class _Group extends StatelessWidget {
  const _Group({required this.children});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(t.radiusCard),
        boxShadow: t.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < children.length; i++) ...[
            children[i],
            if (i < children.length - 1) Divider(height: 1, color: t.line),
          ],
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.loading = false,
    this.loadingKey,
  });

  final bool loading;
  final Key? loadingKey;
  final IconData icon;
  final String label;
  final String? subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Pressable(
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: t.minTouch),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: VendoraTokens.s16,
              vertical: VendoraTokens.s8,
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: t.soft,
                    borderRadius: BorderRadius.circular(t.radiusChip),
                  ),
                  child: Icon(icon, color: t.softFg, size: 18),
                ),
                const SizedBox(width: VendoraTokens.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(label, style: tt.bodyMedium!.copyWith(color: t.fg)),
                      if (subtitle != null)
                        Text(
                          subtitle!,
                          style: tt.bodySmall!.copyWith(color: t.muted),
                        ),
                    ],
                  ),
                ),
                if (loading)
                  SizedBox(
                    key: loadingKey,
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: t.softFg,
                    ),
                  )
                else
                  Icon(Icons.chevron_right_rounded, size: 20, color: t.muted),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LogoutSheet extends StatelessWidget {
  const _LogoutSheet();

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final t = context.tokens;
    return SellerSheetFrame(
      children: [
        Text(
          'seller.account.logoutTitle'.tr(),
          style: tt.titleLarge!.copyWith(color: t.fg),
        ),
        const SizedBox(height: VendoraTokens.s8),
        Text(
          'seller.account.logoutBody'.tr(),
          style: tt.bodyMedium!.copyWith(color: t.muted),
        ),
        const SizedBox(height: VendoraTokens.s20),
        Row(
          children: [
            Expanded(
              child: AppButton(
                key: const Key('account.logout.cancel'),
                label: 'seller.common.cancel'.tr(),
                variant: AppButtonVariant.secondary,
                onPressed: () => Navigator.pop(context, false),
              ),
            ),
            const SizedBox(width: VendoraTokens.s12),
            Expanded(
              child: AppButton(
                key: const Key('account.logout.confirm'),
                label: 'seller.account.logout'.tr(),
                variant: AppButtonVariant.destructive,
                onPressed: () => Navigator.pop(context, true),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
