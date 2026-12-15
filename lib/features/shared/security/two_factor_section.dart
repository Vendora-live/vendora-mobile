import 'dart:convert';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/api/app_exception.dart';
import '../../../core/models/two_factor.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../widgets/app_button.dart';
import '../widgets/app_text_field.dart';
import 'two_factor_notifier.dart';

/// Account-settings card for authenticator-app 2FA. Shared by the individual
/// profile and the seller account (the accent comes from the ambient theme).
class TwoFactorSection extends ConsumerWidget {
  const TwoFactorSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final status = ref.watch(twoFactorProvider);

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
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: t.soft,
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.shield_outlined, color: t.softFg, size: 18),
              ),
              const SizedBox(width: VendoraTokens.s12),
              Expanded(
                child: Text(
                  'twofa.title'.tr(),
                  style: tt.labelLarge!.copyWith(color: t.fg),
                ),
              ),
            ],
          ),
          const SizedBox(height: VendoraTokens.s12),
          status.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(VendoraTokens.s12),
              child: Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
            error: (e, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _InlineError(appExceptionText(e)),
                AppButton(
                  key: const Key('twofa.retry'),
                  label: 'common.retry'.tr(),
                  variant: AppButtonVariant.text,
                  onPressed: () =>
                      ref.read(twoFactorProvider.notifier).reload(),
                ),
              ],
            ),
            data: (s) => s.enabled ? _OnView(s) : const _OffView(),
          ),
        ],
      ),
    );
  }
}

class _OffView extends ConsumerWidget {
  const _OffView();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'twofa.offBody'.tr(),
          style: tt.bodyMedium!.copyWith(color: t.muted),
        ),
        const SizedBox(height: VendoraTokens.s12),
        AppButton(
          key: const Key('twofa.turnOn'),
          label: 'twofa.turnOn'.tr(),
          icon: Icons.lock_outline_rounded,
          expanded: true,
          onPressed: () => _openCodeSheet(
            context,
            const _CodeSheet(mode: _SheetMode.enable),
          ),
        ),
      ],
    );
  }
}

class _OnView extends StatelessWidget {
  const _OnView(this.status);
  final TwoFactorStatus status;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.check_circle_rounded, color: t.ok, size: 18),
            const SizedBox(width: VendoraTokens.s6),
            Text('twofa.on'.tr(), style: tt.labelLarge!.copyWith(color: t.ok)),
          ],
        ),
        const SizedBox(height: VendoraTokens.s8),
        Row(
          children: [
            Container(
              key: const Key('twofa.leftCount'),
              padding: const EdgeInsets.symmetric(
                horizontal: VendoraTokens.s10,
                vertical: VendoraTokens.s4,
              ),
              decoration: BoxDecoration(
                color: t.soft,
                borderRadius: BorderRadius.circular(t.radiusPill),
              ),
              child: Text(
                '${status.recoveryCodesLeft}',
                style: tt.labelLarge!.copyWith(color: t.softFg),
              ),
            ),
            const SizedBox(width: VendoraTokens.s8),
            Expanded(
              child: Text(
                'twofa.codesLeft'.tr(),
                style: tt.bodyMedium!.copyWith(color: t.muted),
              ),
            ),
          ],
        ),
        const SizedBox(height: VendoraTokens.s12),
        AppButton(
          key: const Key('twofa.regenerate'),
          label: 'twofa.regenerate'.tr(),
          variant: AppButtonVariant.secondary,
          icon: Icons.refresh_rounded,
          expanded: true,
          onPressed: () => _openCodeSheet(
            context,
            const _CodeSheet(mode: _SheetMode.regenerate),
          ),
        ),
        const SizedBox(height: VendoraTokens.s8),
        AppButton(
          key: const Key('twofa.turnOff'),
          label: 'twofa.turnOff'.tr(),
          variant: AppButtonVariant.destructive,
          icon: Icons.lock_open_rounded,
          expanded: true,
          onPressed: () => _openCodeSheet(
            context,
            const _CodeSheet(mode: _SheetMode.disable),
          ),
        ),
      ],
    );
  }
}

/// Opens the code sheet; when it returns new recovery codes, shows them once.
Future<void> _openCodeSheet(BuildContext context, Widget sheet) async {
  final codes = await showModalBottomSheet<List<String>>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => sheet,
  );
  if (codes == null || codes.isEmpty || !context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    isDismissible: false,
    enableDrag: false,
    showDragHandle: true,
    builder: (_) => _RecoveryCodesSheet(codes),
  );
}

enum _SheetMode { enable, regenerate, disable }

/// Asks for a code. [_SheetMode.enable] first loads the QR + secret; the other
/// modes accept a 6-digit code or a recovery code. Pops with the new recovery
/// codes (enable / regenerate) or an empty list (disable).
class _CodeSheet extends ConsumerStatefulWidget {
  const _CodeSheet({required this.mode});
  final _SheetMode mode;

  @override
  ConsumerState<_CodeSheet> createState() => _CodeSheetState();
}

class _CodeSheetState extends ConsumerState<_CodeSheet> {
  final _ctrl = TextEditingController();
  TwoFactorSetup? _setup;
  Object? _setupError;
  String? _error;
  String? _fieldError;
  bool _busy = false;

  bool get _isEnable => widget.mode == _SheetMode.enable;

  @override
  void initState() {
    super.initState();
    if (_isEnable) _loadSetup();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _loadSetup() async {
    setState(() => _setupError = null);
    try {
      final s = await ref.read(twoFactorProvider.notifier).setup();
      if (mounted) setState(() => _setup = s);
    } catch (e) {
      if (mounted) setState(() => _setupError = e);
    }
  }

  Future<void> _submit() async {
    final code = _ctrl.text.trim();
    if (code.isEmpty) {
      setState(() => _fieldError = 'twofa.codeRequired'.tr());
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _fieldError = null;
    });
    final n = ref.read(twoFactorProvider.notifier);
    try {
      final List<String> result = switch (widget.mode) {
        _SheetMode.enable => await n.enable(code),
        _SheetMode.regenerate => await n.regenerate(code),
        _SheetMode.disable => await n.disable(code).then((_) => <String>[]),
      };
      if (mounted) Navigator.pop(context, result);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = appExceptionText(e);
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final (title, body, confirm) = switch (widget.mode) {
      _SheetMode.enable => (
        'twofa.setupTitle'.tr(),
        'twofa.setupBody'.tr(),
        'twofa.enable'.tr(),
      ),
      _SheetMode.regenerate => (
        'twofa.regenerateTitle'.tr(),
        'twofa.regeneratePrompt'.tr(),
        'twofa.regenerateConfirm'.tr(),
      ),
      _SheetMode.disable => (
        'twofa.turnOffTitle'.tr(),
        'twofa.turnOffBody'.tr(),
        'twofa.turnOff'.tr(),
      ),
    };

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        VendoraTokens.screenPadding,
        0,
        VendoraTokens.screenPadding,
        VendoraTokens.s24 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: tt.titleLarge!.copyWith(color: t.fg)),
          const SizedBox(height: VendoraTokens.s8),
          Text(body, style: tt.bodyMedium!.copyWith(color: t.muted)),
          const SizedBox(height: VendoraTokens.s16),
          if (_isEnable) ...[
            if (_setupError != null) ...[
              _InlineError(appExceptionText(_setupError!)),
              AppButton(
                key: const Key('twofa.setupRetry'),
                label: 'common.retry'.tr(),
                variant: AppButtonVariant.text,
                onPressed: _loadSetup,
              ),
            ] else if (_setup == null)
              const Padding(
                padding: EdgeInsets.all(VendoraTokens.s24),
                child: Center(child: CircularProgressIndicator()),
              )
            else
              _SetupBlock(_setup!),
            const SizedBox(height: VendoraTokens.s16),
          ],
          if (!_isEnable || _setup != null) ...[
            AppTextField(
              key: const Key('twofa.code'),
              label: _isEnable ? 'auth.totp.code'.tr() : 'twofa.codeLabel'.tr(),
              hint: _isEnable ? '123456' : 'twofa.codeHint'.tr(),
              controller: _ctrl,
              errorText: _fieldError,
              keyboardType: _isEnable
                  ? TextInputType.number
                  : TextInputType.text,
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.oneTimeCode],
              onSubmitted: (_) => _submit(),
            ),
            if (_error != null) ...[
              const SizedBox(height: VendoraTokens.s8),
              _InlineError(_error!),
            ],
            const SizedBox(height: VendoraTokens.s16),
            Row(
              children: [
                Expanded(
                  child: AppButton(
                    key: const Key('twofa.cancel'),
                    label: 'common.cancel'.tr(),
                    variant: AppButtonVariant.secondary,
                    onPressed: _busy ? null : () => Navigator.pop(context),
                  ),
                ),
                const SizedBox(width: VendoraTokens.s12),
                Expanded(
                  child: AppButton(
                    key: const Key('twofa.confirm'),
                    label: confirm,
                    variant: widget.mode == _SheetMode.disable
                        ? AppButtonVariant.destructive
                        : AppButtonVariant.primary,
                    loading: _busy,
                    onPressed: _submit,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _SetupBlock extends StatelessWidget {
  const _SetupBlock(this.setup);
  final TwoFactorSetup setup;

  Uint8List? _qrBytes() {
    final i = setup.qrImageUrl.indexOf(',');
    if (i < 0) return null;
    try {
      return base64Decode(setup.qrImageUrl.substring(i + 1));
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final bytes = _qrBytes();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.all(VendoraTokens.s12),
            decoration: BoxDecoration(
              // A QR code needs a light backdrop in both themes.
              color: VendoraTokens.light.card,
              borderRadius: BorderRadius.circular(t.radiusCard),
            ),
            child: bytes == null
                ? Icon(Icons.qr_code_2_rounded, size: 180, color: t.muted)
                : Image.memory(
                    bytes,
                    key: const Key('twofa.qr'),
                    width: 180,
                    height: 180,
                    filterQuality: FilterQuality.none,
                    semanticLabel: 'twofa.qrLabel'.tr(),
                    errorBuilder: (_, _, _) => Icon(
                      Icons.qr_code_2_rounded,
                      size: 180,
                      color: t.muted,
                    ),
                  ),
          ),
        ),
        const SizedBox(height: VendoraTokens.s12),
        Text(
          'twofa.samePhoneNote'.tr(),
          style: tt.bodySmall!.copyWith(color: t.muted),
        ),
        const SizedBox(height: VendoraTokens.s8),
        _CopyButton(
          key: const Key('twofa.copyKey'),
          text: setup.secret,
          label: 'twofa.copyKey'.tr(),
          copiedLabel: 'twofa.keyCopied'.tr(),
        ),
      ],
    );
  }
}

/// Recovery codes, shown once. Can't be dismissed by a swipe or a tap outside.
class _RecoveryCodesSheet extends StatelessWidget {
  const _RecoveryCodesSheet(this.codes);
  final List<String> codes;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        VendoraTokens.screenPadding,
        0,
        VendoraTokens.screenPadding,
        VendoraTokens.s24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'twofa.codesTitle'.tr(),
            style: tt.titleLarge!.copyWith(color: t.fg),
          ),
          const SizedBox(height: VendoraTokens.s8),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.warning_amber_rounded, color: t.error, size: 20),
              const SizedBox(width: VendoraTokens.s8),
              Expanded(
                child: Text(
                  'twofa.saveNow'.tr(),
                  style: tt.bodyMedium!.copyWith(color: t.fg),
                ),
              ),
            ],
          ),
          const SizedBox(height: VendoraTokens.s16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(VendoraTokens.s16),
            decoration: BoxDecoration(
              color: t.soft,
              borderRadius: BorderRadius.circular(t.radiusInput),
            ),
            child: Wrap(
              spacing: VendoraTokens.s24,
              runSpacing: VendoraTokens.s8,
              children: [
                for (final c in codes)
                  SelectableText(
                    c,
                    style: tt.bodyLarge!.copyWith(
                      color: t.softFg,
                      fontFamily: 'monospace',
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: VendoraTokens.s16),
          _CopyButton(
            key: const Key('twofa.copyAll'),
            text: codes.join('\n'),
            label: 'twofa.copyAll'.tr(),
            copiedLabel: 'twofa.codesCopied'.tr(),
          ),
          const SizedBox(height: VendoraTokens.s8),
          AppButton(
            key: const Key('twofa.done'),
            label: 'twofa.saved'.tr(),
            expanded: true,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}

/// Confirms on the button itself: a snackbar would open behind the sheet.
class _CopyButton extends StatefulWidget {
  const _CopyButton({
    super.key,
    required this.text,
    required this.label,
    required this.copiedLabel,
  });
  final String text;
  final String label;
  final String copiedLabel;

  @override
  State<_CopyButton> createState() => _CopyButtonState();
}

class _CopyButtonState extends State<_CopyButton> {
  bool _copied = false;

  @override
  Widget build(BuildContext context) {
    return AppButton(
      label: _copied ? widget.copiedLabel : widget.label,
      variant: AppButtonVariant.secondary,
      icon: _copied ? Icons.check_rounded : Icons.copy_rounded,
      expanded: true,
      onPressed: () async {
        await Clipboard.setData(ClipboardData(text: widget.text));
        if (mounted) setState(() => _copied = true);
      },
    );
  }
}

/// Icon + text so an error is never colour alone.
class _InlineError extends StatelessWidget {
  const _InlineError(this.message);
  final String message;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.error_outline_rounded, size: 18, color: t.error),
        const SizedBox(width: VendoraTokens.s8),
        Expanded(
          child: Text(
            message,
            style: Theme.of(
              context,
            ).textTheme.bodySmall!.copyWith(color: t.error),
          ),
        ),
      ],
    );
  }
}
