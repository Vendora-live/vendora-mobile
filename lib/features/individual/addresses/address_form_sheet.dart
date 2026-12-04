import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/models/address.dart';
import '../../../core/theme/app_colors.dart';
import 'addresses_controller.dart';

/// Opens the add/edit address form. Returns the saved [Address], or null if
/// dismissed. Reused by the addresses screen and by checkout.
Future<Address?> showAddressFormSheet(
  BuildContext context, {
  Address? existing,
}) {
  return showModalBottomSheet<Address>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => AddressFormSheet(existing: existing),
  );
}

class AddressFormSheet extends ConsumerStatefulWidget {
  const AddressFormSheet({super.key, this.existing});

  final Address? existing;

  @override
  ConsumerState<AddressFormSheet> createState() => _AddressFormSheetState();
}

class _AddressFormSheetState extends ConsumerState<AddressFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final _city = TextEditingController(text: widget.existing?.city);
  late final _district = TextEditingController(text: widget.existing?.district);
  late final _full = TextEditingController(text: widget.existing?.fullAddress);
  late final _phone = TextEditingController(text: widget.existing?.phoneNumber);
  late final _zip = TextEditingController(text: widget.existing?.zipCode);

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [_city, _district, _full, _phone, _zip]) {
      c.dispose();
    }
    super.dispose();
  }

  String? _required(String? v) =>
      v == null || v.trim().isEmpty ? 'addresses.required'.tr() : null;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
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
    bool required = true,
    TextInputType? type,
    TextInputAction action = TextInputAction.next,
    int maxLines = 1,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        key: key,
        controller: c,
        keyboardType: type,
        textInputAction: action,
        maxLines: maxLines,
        enabled: !_saving,
        decoration: InputDecoration(
          labelText: labelKey.tr() + (required ? ' *' : ''),
        ),
        validator: required ? _required : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                (editing ? 'addresses.edit' : 'addresses.add').tr(),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 13,
                    ),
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
                maxLines: 2,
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
              const SizedBox(height: 4),
              FilledButton(
                key: const Key('address-save'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : Text('addresses.save'.tr()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
