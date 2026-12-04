import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/models/address.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_text_field.dart';
import 'addresses_controller.dart';

/// Opens the add/edit address form. Returns the saved [Address], or null if
/// dismissed. Reused by the addresses screen and by checkout.
Future<Address?> showAddressFormSheet(
  BuildContext context, {
  Address? existing,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final saved = await showModalBottomSheet<Address>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => AddressFormSheet(existing: existing),
  );
  if (saved != null) {
    messenger.showSnackBar(SnackBar(content: Text('addresses.saved'.tr())));
  }
  return saved;
}

class AddressFormSheet extends ConsumerStatefulWidget {
  const AddressFormSheet({super.key, this.existing});

  final Address? existing;

  @override
  ConsumerState<AddressFormSheet> createState() => _AddressFormSheetState();
}

class _AddressFormSheetState extends ConsumerState<AddressFormSheet> {
  late final _city = TextEditingController(text: widget.existing?.city);
  late final _district = TextEditingController(text: widget.existing?.district);
  late final _full = TextEditingController(text: widget.existing?.fullAddress);
  late final _phone = TextEditingController(text: widget.existing?.phoneNumber);
  late final _zip = TextEditingController(text: widget.existing?.zipCode);

  bool _saving = false;
  String? _error;
  final Set<TextEditingController> _invalid = {};

  @override
  void dispose() {
    for (final c in [_city, _district, _full, _phone, _zip]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    final empty = {
      for (final c in [_city, _district, _full, _phone, _zip])
        if (c.text.trim().isEmpty) c,
    };
    if (empty.isNotEmpty) {
      setState(
        () => _invalid
          ..clear()
          ..addAll(empty),
      );
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    final input = AddressInput(
      city: _city.text.trim(),
      district: _district.text.trim(),
      fullAddress: _full.text.trim(),
      phoneNumber: _phone.text.trim(),
      zipCode: _zip.text.trim(),
    );
    final notifier = ref.read(addressesProvider.notifier);
    try {
      final existing = widget.existing;
      late final Address saved;
      if (existing == null) {
        saved = await notifier.add(input);
      } else {
        await notifier.edit(existing.id, input);
        saved = ref
            .read(addressesProvider)
            .requireValue
            .firstWhere((a) => a.id == existing.id);
      }
      if (mounted) Navigator.of(context).pop(saved);
    } catch (e) {
      if (!mounted) return;
      final ex = AppException.from(e);
      setState(() {
        _saving = false;
        _error = ex is ValidationException && ex.message != null
            ? ex.message
            : ex.messageKey.tr();
      });
    }
  }

  Widget _field(
    Key key,
    TextEditingController c,
    String labelKey, {
    TextInputType? type,
    TextInputAction action = TextInputAction.next,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: VendoraTokens.s12),
      child: AppTextField(
        key: key,
        controller: c,
        label: '${labelKey.tr()} *',
        keyboardType: type,
        textInputAction: action,
        enabled: !_saving,
        errorText: _invalid.contains(c) ? 'addresses.required'.tr() : null,
        onChanged: (_) {
          if (_invalid.contains(c)) setState(() => _invalid.remove(c));
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        VendoraTokens.s20,
        VendoraTokens.s8,
        VendoraTokens.s20,
        VendoraTokens.s20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              (editing ? 'addresses.edit' : 'addresses.add').tr(),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: VendoraTokens.s16),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: VendoraTokens.s12),
                child: Text(
                  _error!,
                  style: Theme.of(
                    context,
                  ).textTheme.bodySmall!.copyWith(color: context.tokens.error),
                ),
              ),
            _field(const Key('address-city'), _city, 'addresses.city'),
            _field(
              const Key('address-district'),
              _district,
              'addresses.district',
            ),
            _field(
              const Key('address-full'),
              _full,
              'addresses.fullAddress',
              type: TextInputType.streetAddress,
            ),
            _field(
              const Key('address-phone'),
              _phone,
              'addresses.phone',
              type: TextInputType.phone,
            ),
            _field(
              const Key('address-zip'),
              _zip,
              'addresses.zipCode',
              type: TextInputType.number,
              action: TextInputAction.done,
            ),
            const SizedBox(height: VendoraTokens.s4),
            AppButton(
              key: const Key('address-save'),
              expanded: true,
              label: 'addresses.save'.tr(),
              loading: _saving,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
