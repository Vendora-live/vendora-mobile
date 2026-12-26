import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/theme_mode_provider.dart';
import '../../../core/theme/vendora_tokens.dart';
import '../../shared/notifications/push_switch.dart';

/// Language (EN/TR) and theme (system/light/dark) switches.
/// Both apply to the whole app immediately and are persisted
/// (language by easy_localization, theme by [themeModeProvider]).
class SettingsSection extends ConsumerWidget {
  const SettingsSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    final mode = ref.watch(themeModeProvider);
    final lang = context.locale.languageCode;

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
          Text(
            'profile.language'.tr(),
            style: tt.labelLarge!.copyWith(color: t.fg),
          ),
          const SizedBox(height: VendoraTokens.s8),
          SegmentedChoice<String>(
            keyPrefix: 'settings.language',
            value: lang,
            options: [
              ('en', 'profile.langEnglish'.tr()),
              ('tr', 'profile.langTurkish'.tr()),
            ],
            onChanged: (code) => context.setLocale(Locale(code)),
          ),
          const SizedBox(height: VendoraTokens.s16),
          Text(
            'profile.theme'.tr(),
            style: tt.labelLarge!.copyWith(color: t.fg),
          ),
          const SizedBox(height: VendoraTokens.s8),
          SegmentedChoice<ThemeMode>(
            keyPrefix: 'settings.theme',
            value: mode,
            keyOf: (m) => m.name,
            options: [
              (ThemeMode.system, 'profile.themeSystem'.tr()),
              (ThemeMode.light, 'profile.themeLight'.tr()),
              (ThemeMode.dark, 'profile.themeDark'.tr()),
            ],
            onChanged: (m) => ref.read(themeModeProvider.notifier).set(m),
          ),
          const PushSwitch(),
        ],
      ),
    );
  }
}

/// Soft segmented control. Each segment has key `<keyPrefix>.<keyOf(value)>`.
class SegmentedChoice<T> extends StatelessWidget {
  const SegmentedChoice({
    super.key,
    required this.keyPrefix,
    required this.value,
    required this.options,
    required this.onChanged,
    this.keyOf,
  });

  final String keyPrefix;
  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;
  final String Function(T)? keyOf;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.all(VendoraTokens.s4),
      decoration: BoxDecoration(
        color: t.soft,
        borderRadius: BorderRadius.circular(t.radiusChip),
      ),
      child: Row(
        children: [
          for (final (v, label) in options)
            Expanded(
              child: Semantics(
                button: true,
                selected: v == value,
                child: InkWell(
                  key: Key('$keyPrefix.${keyOf?.call(v) ?? v}'),
                  borderRadius: BorderRadius.circular(t.radiusChip - 2),
                  onTap: () => onChanged(v),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    constraints: BoxConstraints(minHeight: t.minTouch - 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: v == value ? t.card : t.soft,
                      borderRadius: BorderRadius.circular(t.radiusChip - 2),
                    ),
                    child: Text(
                      label,
                      style: tt.labelLarge!.copyWith(
                        color: v == value ? t.primary : t.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
