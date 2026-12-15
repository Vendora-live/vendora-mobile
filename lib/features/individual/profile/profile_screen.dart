import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/providers/auth_provider.dart';
import '../../shared/providers/profile_provider.dart';
import '../../shared/sheets/edit_name_sheet.dart';
import '../../shared/security/two_factor_section.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/pressable.dart';
import 'settings_section.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider);
    if (user == null) return const SizedBox.shrink();

    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final fullName = ref.watch(myProfileProvider).valueOrNull?.fullName ?? '';
    final name = fullName.isNotEmpty ? fullName : user.email.split('@').first;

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
              'profile.title'.tr(),
              style: tt.headlineSmall!.copyWith(color: t.fg),
            ),
            const SizedBox(height: VendoraTokens.s16),
            _HeaderCard(
              name: name,
              email: user.email,
              onEdit: () => showEditNameSheet(context, withLocation: true),
            ),
            const SizedBox(height: VendoraTokens.s20),
            _SectionLabel('profile.shopping'.tr()),
            _MenuCard(
              items: [
                _MenuItem(
                  icon: Icons.receipt_long_rounded,
                  label: 'profile.myOrders'.tr(),
                  onTap: () => context.go('/individual/orders'),
                ),
                _MenuItem(
                  icon: Icons.favorite_border_rounded,
                  label: 'profile.myWishlist'.tr(),
                  onTap: () => context.go('/individual/wishlist'),
                ),
                _MenuItem(
                  icon: Icons.assignment_return_outlined,
                  label: 'profile.myRefunds'.tr(),
                  onTap: () => context.push('/individual/refunds'),
                ),
                _MenuItem(
                  icon: Icons.local_shipping_outlined,
                  label: 'profile.trackPackage'.tr(),
                  onTap: () => context.push('/individual/track'),
                ),
                _MenuItem(
                  icon: Icons.storefront_outlined,
                  label: 'profile.stores'.tr(),
                  onTap: () => context.push('/individual/stores'),
                ),
                _MenuItem(
                  icon: Icons.location_on_outlined,
                  label: 'addresses.title'.tr(),
                  onTap: () => context.push('/individual/addresses'),
                ),
                _MenuItem(
                  icon: Icons.shopping_bag_outlined,
                  label: 'profile.myCart'.tr(),
                  onTap: () => context.go('/individual/cart'),
                ),
              ],
            ),
            const SizedBox(height: VendoraTokens.s20),
            _SectionLabel('profile.settings'.tr()),
            const SettingsSection(),
            const SizedBox(height: VendoraTokens.s12),
            const TwoFactorSection(),
            const SizedBox(height: VendoraTokens.s24),
            AppButton(
              label: 'profile.logout'.tr(),
              variant: AppButtonVariant.destructive,
              icon: Icons.logout_rounded,
              expanded: true,
              onPressed: () => _confirmLogout(context, ref),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context, WidgetRef ref) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('profile.logoutConfirm'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('common.cancel'.tr()),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: ctx.tokens.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('profile.logout'.tr()),
          ),
        ],
      ),
    );
    if (ok == true && context.mounted) {
      await ref.read(authProvider.notifier).logout();
    }
  }
}

class _HeaderCard extends StatelessWidget {
  const _HeaderCard({
    required this.name,
    required this.email,
    required this.onEdit,
  });
  final String name;
  final String email;
  final VoidCallback onEdit;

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
            alignment: Alignment.center,
            decoration: BoxDecoration(color: t.soft, shape: BoxShape.circle),
            child: Text(
              name.isEmpty ? '?' : name[0].toUpperCase(),
              style: tt.titleLarge!.copyWith(color: t.softFg),
            ),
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
          IconButton(
            key: const Key('profile.editName'),
            tooltip: 'profile.editProfile'.tr(),
            icon: Icon(Icons.edit_outlined, color: t.muted),
            onPressed: onEdit,
          ),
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

class _MenuItem {
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
}

class _MenuCard extends StatelessWidget {
  const _MenuCard({required this.items});
  final List<_MenuItem> items;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(t.radiusCard),
        boxShadow: t.cardShadow,
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            Pressable(
              child: InkWell(
                onTap: items[i].onTap,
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
                          child: Icon(items[i].icon, color: t.softFg, size: 18),
                        ),
                        const SizedBox(width: VendoraTokens.s12),
                        Expanded(
                          child: Text(
                            items[i].label,
                            style: tt.bodyMedium!.copyWith(color: t.fg),
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: t.muted,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (i < items.length - 1) Divider(height: 1, color: t.line),
          ],
        ],
      ),
    );
  }
}
