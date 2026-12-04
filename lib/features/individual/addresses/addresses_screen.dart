import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/models/address.dart';
import '../../../core/theme/app_colors.dart';
import '../../shared/widgets/error_retry_view.dart';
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
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => ErrorRetryView(error: e, onRetry: notifier.load),
        data: (list) => list.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_off_outlined,
                        size: 48,
                        color: AppColors.textMuted,
                      ),
                      const SizedBox(height: 12),
                      Text('addresses.empty'.tr(), textAlign: TextAlign.center),
                    ],
                  ),
                ),
              )
            : ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(height: 10),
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
            child: Text(
              'addresses.delete'.tr(),
              style: const TextStyle(color: AppColors.error),
            ),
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${address.district}, ${address.city}',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(address.fullAddress),
                  const SizedBox(height: 4),
                  Text(
                    [
                      address.phoneNumber,
                      if (address.zipCode != null) address.zipCode!,
                    ].join(' · '),
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              key: Key('address-edit-${address.id}'),
              tooltip: 'addresses.edit'.tr(),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => showAddressFormSheet(context, existing: address),
            ),
            IconButton(
              key: Key('address-delete-${address.id}'),
              tooltip: 'addresses.delete'.tr(),
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              icon: const Icon(Icons.delete_outline, color: AppColors.error),
              onPressed: () => _delete(context, ref),
            ),
          ],
        ),
      ),
    );
  }
}
