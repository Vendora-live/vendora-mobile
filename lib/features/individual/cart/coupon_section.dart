import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/providers/cart_provider.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_text_field.dart';

/// Coupon block of the cart: a code field + Apply, which turns into an
/// applied-coupon card with a remove button. One coupon per cart; the backend
/// decides validity and the discount (we only show what it returns).
class CouponSection extends ConsumerStatefulWidget {
  const CouponSection({super.key, required this.appliedCode});

  /// `Cart.appliedCouponCode`; non-empty switches to the applied card.
  final String? appliedCode;

  @override
  ConsumerState<CouponSection> createState() => _CouponSectionState();
}

class _CouponSectionState extends ConsumerState<CouponSection> {
  final _controller = TextEditingController();
  String? _error;
  bool _applying = false;
  bool _removing = false;

  bool get _hasCoupon => widget.appliedCode?.isNotEmpty ?? false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    final upper = value.toUpperCase();
    if (upper != value) {
      _controller.value = TextEditingValue(
        text: upper,
        selection: TextSelection.collapsed(offset: upper.length),
      );
    }
    setState(() => _error = null);
  }

  Future<void> _apply() async {
    final code = _controller.text.trim();
    if (code.isEmpty || _applying) return;
    setState(() {
      _applying = true;
      _error = null;
    });
    try {
      await ref.read(cartProvider.notifier).applyCoupon(code);
      _controller.clear();
      if (mounted) setState(() => _applying = false);
    } catch (e) {
      if (mounted) {
        setState(() {
          _applying = false;
          _error = appExceptionText(e);
        });
      }
    }
  }

  Future<void> _remove() async {
    if (_removing) return;
    setState(() => _removing = true);
    try {
      await ref.read(cartProvider.notifier).removeCoupon();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(appExceptionText(e))));
      }
    } finally {
      if (mounted) setState(() => _removing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Container(
      padding: const EdgeInsets.all(VendoraTokens.s16),
      decoration: BoxDecoration(
        color: t.card,
        borderRadius: BorderRadius.circular(t.radiusCard),
        boxShadow: t.cardShadow,
      ),
      child: _hasCoupon ? _applied(context) : _entry(context),
    );
  }

  Widget _entry(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final labelHeight =
        MediaQuery.textScalerOf(
          context,
        ).scale(tt.labelLarge!.fontSize! * (tt.labelLarge!.height ?? 1.4)) +
        VendoraTokens.s6;
    final t = context.tokens;
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: AppTextField(
            key: const Key('coupon.field'),
            label: 'coupon.label'.tr(),
            hint: 'coupon.hint'.tr(),
            controller: _controller,
            // Empty string = error border only; the message is rendered
            // full-width below (the field is too narrow for it).
            errorText: _error == null ? null : '',
            enabled: !_applying,
            textInputAction: TextInputAction.done,
            onChanged: _onChanged,
            onSubmitted: (_) => _apply(),
          ),
        ),
        const SizedBox(width: VendoraTokens.s8),
        Padding(
          padding: EdgeInsets.only(top: labelHeight),
          child: ListenableBuilder(
            listenable: _controller,
            builder: (context, _) => AppButton(
              key: const Key('coupon.apply'),
              label: 'coupon.apply'.tr(),
              loading: _applying,
              onPressed: _controller.text.trim().isEmpty ? null : _apply,
            ),
          ),
        ),
      ],
    );
    if (_error == null) return row;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        row,
        Semantics(
          liveRegion: true,
          child: Text(
            _error!,
            key: const Key('coupon.error'),
            style: tt.bodySmall!.copyWith(color: t.error),
          ),
        ),
      ],
    );
  }

  Widget _applied(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text('coupon.label'.tr(), style: tt.labelLarge!.copyWith(color: t.fg)),
        const SizedBox(height: VendoraTokens.s8),
        Container(
          key: const Key('coupon.applied'),
          padding: const EdgeInsets.only(left: VendoraTokens.s12),
          decoration: BoxDecoration(
            color: t.soft,
            borderRadius: BorderRadius.circular(t.radiusInput),
          ),
          child: Row(
            children: [
              ExcludeSemantics(
                child: Icon(Icons.verified_outlined, color: t.softFg),
              ),
              const SizedBox(width: VendoraTokens.s10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.appliedCode!,
                      style: tt.titleSmall!.copyWith(color: t.softFg),
                    ),
                    Text(
                      'coupon.applied'.tr(),
                      style: tt.bodySmall!.copyWith(color: t.softFg),
                    ),
                  ],
                ),
              ),
              _removing
                  ? SizedBox(
                      key: const Key('coupon.removing'),
                      width: t.minTouch,
                      height: t.minTouch,
                      child: Center(
                        child: SizedBox.square(
                          dimension: VendoraTokens.s20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: t.softFg,
                          ),
                        ),
                      ),
                    )
                  : IconButton(
                      key: const Key('coupon.remove'),
                      tooltip: 'coupon.remove'.tr(),
                      constraints: BoxConstraints(
                        minWidth: t.minTouch,
                        minHeight: t.minTouch,
                      ),
                      color: t.softFg,
                      icon: const Icon(Icons.close_rounded),
                      onPressed: _remove,
                    ),
            ],
          ),
        ),
      ],
    );
  }
}
