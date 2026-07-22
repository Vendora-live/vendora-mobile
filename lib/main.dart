import 'dart:io';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'app.dart';
import 'core/config/app_config.dart';

void main() async {
  // Flutter motorunu ayağa kaldır
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // 1. Dil dosyalarını başlat
    await EasyLocalization.ensureInitialized();
  } catch (e) {
    debugPrint("EasyLocalization Hatası: $e (assets/i18n klasörünü ve pubspec.yaml dosyasını kontrol et)");
  }

  try {
    // 2. Stripe'ı sadece mobil cihazlarda başlat (Windows/Web'de çökmesini engeller)
    if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
      Stripe.publishableKey = AppConfig.stripePublishableKey;
      await Stripe.instance.applySettings();
    }
  } catch (e) {
    debugPrint("Stripe Hatası: $e (Android için MainActivity.kt dosyasını FlutterFragmentActivity yaptınız mı?)");
  }

  // 3. Her şeye rağmen uygulamayı çalıştır
  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('tr')],
      path: 'assets/i18n',
      fallbackLocale: const Locale('en'),
      child: const ProviderScope(
        child: VendoraApp(),
      ),
    ),
  );
}