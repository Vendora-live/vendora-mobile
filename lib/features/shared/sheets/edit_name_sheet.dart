import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/models/customer_profile.dart';
import '../../../core/services/profile_service.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../providers/profile_provider.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';

/// Edit first/last name (`PUT /api/customer-profiles/my-profile/update`).
/// Shared by the individual profile ([withLocation]: also city, state, country)
/// and the seller account. Returns true when saved, null when dismissed.
Future<bool?> showEditNameSheet(
  BuildContext context, {
  bool withLocation = false,
}) => showModalBottomSheet<bool>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (_) => EditNameForm(withLocation: withLocation),
);

class EditNameForm extends ConsumerStatefulWidget {
  const EditNameForm({super.key, this.withLocation = false});
  final bool withLocation;

  @override
  ConsumerState<EditNameForm> createState() => _EditNameFormState();
}

class _EditNameFormState extends ConsumerState<EditNameForm> {
  static const _max = 50;
  late final TextEditingController _first;
  late final TextEditingController _last;
  late final TextEditingController _city;
  late final TextEditingController _state;
  late final TextEditingController _country;
  CustomerProfile? _profile;
  bool _sending = false;
  String? _firstError;
  String? _lastError;
  String? _error;

  @override
  void initState() {
    super.initState();
    _profile = ref.read(myProfileProvider).valueOrNull;
    _first = TextEditingController(text: _profile?.firstName ?? '');
    _last = TextEditingController(text: _profile?.lastName ?? '');
    _city = TextEditingController(text: _profile?.city ?? '');
    _state = TextEditingController(text: _profile?.state ?? '');
    _country = TextEditingController(text: _profile?.country ?? '');
  }

  @override
  void dispose() {
    _first.dispose();
    _last.dispose();
    _city.dispose();
    _state.dispose();
    _country.dispose();
    super.dispose();
  }

  String? _check(String v) => v.isEmpty
      ? 'auth.required'.tr()
      : (v.length > _max ? 'auth.nameTooLong'.tr() : null);

  /// '' clears a saved value; null when there was nothing and still isn't.
  String? _optional(TextEditingController c, String? saved) {
    final v = c.text.trim();
    return v.isEmpty && saved == null ? null : v;
  }

  Future<void> _save() async {
    final first = _first.text.trim();
    final last = _last.text.trim();
    setState(() {
      _firstError = _check(first);
      _lastError = _check(last);
      _error = null;
    });
    if (_firstError != null || _lastError != null) return;
    setState(() => _sending = true);
    final p = _profile;
    try {
      await ref
          .read(profileServiceProvider)
          .updateMyProfile(
            firstName: first,
            lastName: last,
            age: p?.age,
            city: _optional(_city, p?.city),
            state: _optional(_state, p?.state),
            country: _optional(_country, p?.country),
          );
      ref.invalidate(myProfileProvider);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = appExceptionText(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return SingleChildScrollView(
      key: const Key('sheet.editName'),
      padding: EdgeInsets.fromLTRB(
        VendoraTokens.screenPadding,
        0,
        VendoraTokens.screenPadding,
        MediaQuery.of(context).viewInsets.bottom + VendoraTokens.s24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              (widget.withLocation ? 'profile.editProfile' : 'profile.editName')
                  .tr(),
              style: tt.titleLarge!.copyWith(color: t.fg),
            ),
          ),
          const SizedBox(height: VendoraTokens.s16),
          AppTextField(
            key: const Key('editName.first'),
            label: 'auth.firstName'.tr(),
            controller: _first,
            errorText: _firstError,
            enabled: !_sending,
            textInputAction: TextInputAction.next,
            autofillHints: const [AutofillHints.givenName],
            onChanged: (_) => setState(() => _firstError = null),
          ),
          const SizedBox(height: VendoraTokens.s16),
          AppTextField(
            key: const Key('editName.last'),
            label: 'auth.lastName'.tr(),
            controller: _last,
            errorText: _lastError,
            enabled: !_sending,
            textInputAction: widget.withLocation
                ? TextInputAction.next
                : TextInputAction.done,
            autofillHints: const [AutofillHints.familyName],
            onChanged: (_) => setState(() => _lastError = null),
            onSubmitted: widget.withLocation ? null : (_) => _save(),
          ),
          if (widget.withLocation)
            for (final (id, controller) in [
              ('city', _city),
              ('state', _state),
              ('country', _country),
            ]) ...[
              const SizedBox(height: VendoraTokens.s16),
              AppTextField(
                key: Key('editName.$id'),
                label: 'auth.$id'.tr(),
                controller: controller,
                enabled: !_sending,
                textInputAction: id == 'country'
                    ? TextInputAction.done
                    : TextInputAction.next,
                onSubmitted: id == 'country' ? (_) => _save() : null,
              ),
            ],
          if (_error != null) ...[
            const SizedBox(height: VendoraTokens.s12),
            Semantics(
              liveRegion: true,
              child: Text(
                _error!,
                key: const Key('editName.error'),
                style: tt.bodySmall!.copyWith(color: t.error),
              ),
            ),
          ],
          const SizedBox(height: VendoraTokens.s20),
          AppButton(
            key: const Key('editName.save'),
            label: 'common.save'.tr(),
            expanded: true,
            loading: _sending,
            onPressed: _save,
          ),
        ],
      ),
    );
  }
}
