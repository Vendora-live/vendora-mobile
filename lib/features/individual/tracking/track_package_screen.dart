import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/widgets/app_button.dart';
import '../../shared/widgets/app_text_field.dart';

/// "Track by number" entry (`/individual/track`, guests too): sends the
/// number to the tracking screen.
class TrackPackageScreen extends StatefulWidget {
  const TrackPackageScreen({super.key});

  @override
  State<TrackPackageScreen> createState() => _TrackPackageScreenState();
}

class _TrackPackageScreenState extends State<TrackPackageScreen> {
  final _controller = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final number = _controller.text.trim();
    if (number.isEmpty) {
      setState(() => _error = 'tracking.numberRequired'.tr());
      return;
    }
    setState(() => _error = null);
    context.push('/individual/track/${Uri.encodeComponent(number)}');
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text('tracking.title'.tr())),
      body: ListView(
        padding: const EdgeInsets.all(VendoraTokens.screenPadding),
        children: [
          Text(
            'tracking.byNumberHint'.tr(),
            style: tt.bodyMedium!.copyWith(color: t.muted),
          ),
          const SizedBox(height: VendoraTokens.s16),
          AppTextField(
            label: 'tracking.numberLabel'.tr(),
            hint: 'tracking.numberHint'.tr(),
            controller: _controller,
            errorText: _error,
            textInputAction: TextInputAction.search,
            onChanged: (_) {
              if (_error != null) setState(() => _error = null);
            },
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: VendoraTokens.s16),
          AppButton(
            key: const Key('track-submit'),
            label: 'tracking.track'.tr(),
            icon: Icons.local_shipping_outlined,
            expanded: true,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }
}
