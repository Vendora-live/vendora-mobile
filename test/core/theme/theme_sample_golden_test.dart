import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/core/theme/vendora_tokens.dart';
import '../../support/goldens.dart';

class _Sample extends StatelessWidget {
  const _Sample();

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final tt = Theme.of(context).textTheme;
    return Container(
      width: 360,
      color: t.bg,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Page title', style: tt.headlineSmall),
          Text('Section title', style: tt.titleMedium),
          Text('Body 14 regular text', style: tt.bodyMedium),
          Text('Price 14 bold', style: tt.titleSmall),
          Text('Caption 12', style: tt.labelMedium),
          Text('META 11', style: tt.labelSmall),
          const SizedBox(height: 12),
          Row(
            children: [
              FilledButton(onPressed: () {}, child: const Text('Filled')),
              const SizedBox(width: 8),
              OutlinedButton(onPressed: () {}, child: const Text('Outlined')),
              const SizedBox(width: 8),
              TextButton(onPressed: () {}, child: const Text('Text')),
            ],
          ),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text('Card', style: tt.bodyMedium),
            ),
          ),
          const SizedBox(height: 12),
          const TextField(
            decoration: InputDecoration(
              labelText: 'Email',
              hintText: 'you@example.com',
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final p in t.tiles)
                Container(
                  width: 36,
                  height: 36,
                  margin: const EdgeInsets.only(right: 6),
                  decoration: BoxDecoration(
                    color: p.bg,
                    borderRadius: BorderRadius.circular(t.radiusTile),
                  ),
                  child: Icon(Icons.category, size: 18, color: p.fg),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

void main() {
  goldenTest(
    skip: skipGoldens,
    'theme sample',
    fileName: 'theme_sample',
    builder: () => GoldenTestGroup(
      scenarioConstraints: const BoxConstraints(maxWidth: 360),
      children: [
        GoldenTestScenario(
          name: 'light',
          child: Theme(
            data: AppTheme.light,
            child: const Material(child: _Sample()),
          ),
        ),
        GoldenTestScenario(
          name: 'dark',
          child: Theme(
            data: AppTheme.dark,
            child: const Material(child: _Sample()),
          ),
        ),
      ],
    ),
  );
}
