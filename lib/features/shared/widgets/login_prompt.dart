import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../core/theme/vendora_tokens.dart';
import 'app_button.dart';

void showLoginRequired(BuildContext context) {
  showModalBottomSheet(
    context: context,
    builder: (ctx) {
      final t = ctx.tokens;
      final tt = Theme.of(ctx).textTheme;
      final bottom = MediaQuery.of(ctx).padding.bottom;
      return Padding(
        padding: EdgeInsets.fromLTRB(
          VendoraTokens.s24,
          VendoraTokens.s16,
          VendoraTokens.s24,
          bottom + VendoraTokens.s24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: t.soft,
                borderRadius: BorderRadius.circular(t.radiusSheet),
              ),
              child: Icon(
                Icons.lock_outline_rounded,
                size: 32,
                color: t.softFg,
              ),
            ),
            const SizedBox(height: VendoraTokens.s16),
            Text(
              'auth.loginRequired'.tr(),
              style: tt.titleLarge!.copyWith(color: t.fg),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: VendoraTokens.s8),
            Text(
              'auth.loginRequiredSubtitle'.tr(),
              style: tt.bodyMedium!.copyWith(color: t.muted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: VendoraTokens.s24),
            AppButton(
              label: 'auth.loginButton'.tr(),
              expanded: true,
              onPressed: () {
                ctx.pop();
                context.push('/login');
              },
            ),
            const SizedBox(height: VendoraTokens.s12),
            AppButton(
              label: 'auth.registerButton'.tr(),
              variant: AppButtonVariant.secondary,
              expanded: true,
              onPressed: () {
                ctx.pop();
                context.push('/register');
              },
            ),
          ],
        ),
      );
    },
  );
}
