import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'empty_state.dart';

/// Temporary screen for Phase 3 routes (plans/phase-3.md, Wave 0).
/// Each feature task replaces its placeholder with the real screen.
class PlaceholderScreen extends StatelessWidget {
  const PlaceholderScreen({super.key, required this.titleKey, this.icon});

  /// i18n key of the screen title.
  final String titleKey;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(titleKey.tr())),
    body: EmptyState(
      icon: icon ?? Icons.construction_rounded,
      title: titleKey.tr(),
      message: 'common.comingSoon'.tr(),
    ),
  );
}
