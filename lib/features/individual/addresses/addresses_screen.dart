import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/models/address.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/widgets/empty_state.dart';
import '../../shared/widgets/error_retry_view.dart';
import '../../shared/widgets/skeleton.dart';
import 'address_form_sheet.dart';
import 'addresses_controller.dart';

class AddressesScreen extends ConsumerWidget {
  const AddressesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final addresses = ref.watch(addressesProvider);
    final notifier = ref.read(addressesProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: Text('addresses.title'.tr()),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded),
          tooltip: 'common.back'.tr(),
          onPressed: () => context.canPop()
              ? context.pop()
              : context.go('/individual/profile'),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const Key('address-add'),
        onPressed: () => showAddressFormSheet(context),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: Text('addresses.add'.tr()),
      ),
      body: addresses.when(
        loading: () => ListView.separated(
          physics: const NeverScrollableScrollPhysics(),
          padding: const EdgeInsets.all(VendoraTokens.screenPadding),
          itemCount: 3,
          separatorBuilder: (_, _) => const SizedBox(height: VendoraTokens.s10),
          itemBuilder: (_, _) =>
              const Skeleton(shape: SkeletonShape.box, height: 88),
        ),
        error: (e, _) => ErrorRetryView(error: e, onRetry: notifier.load),
        data: (list) => list.isEmpty
            ? EmptyState(
                icon: Icons.location_off_outlined,
                title: 'addresses.empty'.tr(),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  VendoraTokens.screenPadding,
                  VendoraTokens.s16,
                  VendoraTokens.screenPadding,
                  96,
                ),
                itemCount: list.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: VendoraTokens.s10),
                itemBuilder: (_, i) => _AddressCard(address: list[i]),
              ),
      ),
    );
  }
}

class _AddressCard extends ConsumerWidget {
  const _AddressCard({required this.address});
  final Address address;

  Future<void> _delete(BuildContext context, WidgetRef ref) async {
    final t = context.tokens;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('addresses.deleteTitle'.tr()),
        content: Text('addresses.deleteConfirm'.tr()),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('common.cancel'.tr()),
          ),
          TextButton(
            key: const Key('address-delete-confirm'),
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: t.error),
            child: Text('addresses.delete'.tr()),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref.read(addressesProvider.notifier).remove(address.id);
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppException.from(e).messageKey.tr())),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(
        VendoraTokens.s12,
        VendoraTokens.s12,
        VendoraTokens.s4,
        VendoraTokens.s12,
      ),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(t.radiusCard),
        boxShadow: t.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            width: t.categoryTileSize - VendoraTokens.s8,
            height: t.categoryTileSize - VendoraTokens.s8,
            decoration: BoxDecoration(
              color: t.soft,
              borderRadius: BorderRadius.circular(t.radiusChip),
            ),
            child: ExcludeSemantics(
              child: Icon(Icons.location_on_outlined, color: t.softFg),
            ),
          ),
          const SizedBox(width: VendoraTokens.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${address.district}, ${address.city}',
                  style: tt.titleSmall!.copyWith(color: t.fg),
                ),
                const SizedBox(height: VendoraTokens.s4),
                Text(
                  address.fullAddress,
                  style: tt.bodyMedium!.copyWith(color: t.fg),
                ),
                const SizedBox(height: VendoraTokens.s4),
                Text(
                  [
                    address.phoneNumber,
                    if (address.zipCode != null) address.zipCode!,
                  ].join(' · '),
                  style: tt.bodySmall!.copyWith(color: t.muted),
                ),
              ],
            ),
          ),
          IconButton(
            key: Key('address-edit-${address.id}'),
            tooltip: 'addresses.edit'.tr(),
            constraints: BoxConstraints(
              minWidth: t.minTouch,
              minHeight: t.minTouch,
            ),
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => showAddressFormSheet(context, existing: address),
          ),
          IconButton(
            key: Key('address-delete-${address.id}'),
            tooltip: 'addresses.delete'.tr(),
            constraints: BoxConstraints(
              minWidth: t.minTouch,
              minHeight: t.minTouch,
            ),
            icon: Icon(Icons.delete_outline, color: t.error),
            onPressed: () => _delete(context, ref),
          ),
        ],
      ),
    );
  }
}
