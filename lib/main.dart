import 'dart:io';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'app.dart';
import 'core/config/app_config.dart';
import 'core/push/firebase_push_gateway.dart';
import 'core/push/push_gateway.dart';
import 'core/theme/theme_mode_provider.dart';

void main() async {
  // Flutter motorunu ayağa kaldır
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // 1. Dil dosyalarını başlat
    await EasyLocalization.ensureInitialized();
  } catch (e) {
    debugPrint(
      "EasyLocalization Hatası: $e (assets/i18n klasörünü ve pubspec.yaml dosyasını kontrol et)",
    );
  }

  try {
    // 2. Stripe'ı sadece mobil cihazlarda başlat (Windows/Web'de çökmesini engeller)
    final isMobile = !kIsWeb && (Platform.isAndroid || Platform.isIOS);
    if (AppConfig.shouldInitStripe(
      key: AppConfig.stripePublishableKey,
      isMobile: isMobile,
    )) {
      Stripe.publishableKey = AppConfig.stripePublishableKey;
      await Stripe.instance.applySettings();
    } else if (isMobile) {
      debugPrint(
        'STRIPE_KEY is empty: Stripe init skipped, payments will fail. '
        'Run with --dart-define-from-file=.env.development.json',
      );
    }
  } catch (e) {
    debugPrint(
      "Stripe Hatası: $e (Android için MainActivity.kt dosyasını FlutterFragmentActivity yaptınız mı?)",
    );
  }

  var themeMode = ThemeMode.system;
  try {
    themeMode = await loadSavedThemeMode();
  } catch (e) {
    debugPrint('Theme mode load failed: $e');
  }

  PushGateway? push;
  if (!kIsWeb && Platform.isAndroid) {
    try {
      push = await FirebasePushGateway.start();
    } catch (e) {
      debugPrint('Firebase start failed, no push messages: $e');
    }
  }

  // 3. Her şeye rağmen uygulamayı çalıştır
  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('tr')],
      path: 'assets/i18n',
      fallbackLocale: const Locale('en'),
      child: ProviderScope(
        overrides: [
          initialThemeModeProvider.overrideWithValue(themeMode),
          pushGatewayProvider.overrideWithValue(push),
        ],
        child: const VendoraApp(),
      ),
    ),
  );
}
