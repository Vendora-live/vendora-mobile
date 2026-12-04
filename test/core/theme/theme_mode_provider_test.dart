import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:vendora_mobile/core/theme/theme_mode_provider.dart';

void main() {
  test('defaults to system', () async {
    SharedPreferences.setMockInitialValues({});
    expect(await loadSavedThemeMode(), ThemeMode.system);
    final c = ProviderContainer();
    addTearDown(c.dispose);
    expect(c.read(themeModeProvider), ThemeMode.system);
  });

  test('setting a mode updates state and persists it', () async {
    SharedPreferences.setMockInitialValues({});
    final c = ProviderContainer();
    addTearDown(c.dispose);

    await c.read(themeModeProvider.notifier).set(ThemeMode.dark);

    expect(c.read(themeModeProvider), ThemeMode.dark);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString(themeModeKey), 'dark');
    expect(await loadSavedThemeMode(), ThemeMode.dark);
  });

  test('saved value is loaded at startup into the provider', () async {
    SharedPreferences.setMockInitialValues({themeModeKey: 'light'});
    final saved = await loadSavedThemeMode();
    final c = ProviderContainer(
      overrides: [initialThemeModeProvider.overrideWithValue(saved)],
    );
    addTearDown(c.dispose);
    expect(c.read(themeModeProvider), ThemeMode.light);
  });

  test('unknown saved value falls back to system', () async {
    SharedPreferences.setMockInitialValues({themeModeKey: 'purple'});
    expect(await loadSavedThemeMode(), ThemeMode.system);
  });
}
