import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/vendora_tokens.dart';
import 'push_provider.dart';

/// Push messages on this phone, on or off. Last row of the settings cards;
/// takes no space where push does not exist.
class PushSwitch extends ConsumerWidget {
  const PushSwitch({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final push = ref.watch(pushProvider);
    if (!push.available) return const SizedBox.shrink();
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;

    Future<void> set(bool on) async {
      final messenger = ScaffoldMessenger.of(context);
      final allowed = await ref.read(pushProvider.notifier).setWanted(on);
      if (allowed) return;
      messenger.showSnackBar(
        SnackBar(content: Text('notifications.push.blocked'.tr())),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: VendoraTokens.s16),
      child: MergeSemantics(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'notifications.push.title'.tr(),
                    style: tt.labelLarge!.copyWith(color: t.fg),
                  ),
                  const SizedBox(height: VendoraTokens.s4),
                  Text(
                    'notifications.push.hint'.tr(),
                    style: tt.bodySmall!.copyWith(color: t.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: VendoraTokens.s12),
            Switch(
              key: const Key('settings.push'),
              value: push.isOn,
              inactiveThumbColor: t.muted,
              onChanged: set,
            ),
          ],
        ),
      ),
    );
  }
}
