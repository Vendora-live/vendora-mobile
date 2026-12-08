import 'package:flutter/material.dart';
import 'motion.dart';
import 'vendora_tokens.dart';

class AppTheme {
  static const _heading = 'VarelaRound';
  static const _body = 'Nunito';

  static ThemeData get light => _build(Brightness.light, VendoraTokens.light);
  static ThemeData get dark => _build(Brightness.dark, VendoraTokens.dark);

  static TextTheme _textTheme(VendoraTokens t) {
    TextStyle h(double size) => TextStyle(
      fontFamily: _heading,
      fontSize: size,
      fontWeight: FontWeight.w400,
      color: t.fg,
      height: 1.25,
    );
    TextStyle b(double size, FontWeight w, [Color? c]) => TextStyle(
      fontFamily: _body,
      fontSize: size,
      fontWeight: w,
      color: c ?? t.fg,
      height: 1.4,
    );
    return TextTheme(
      headlineMedium: h(22), // price-large / hero
      headlineSmall: h(20), // page title
      titleLarge: h(18), // product title
      titleMedium: h(16), // section title
      titleSmall: b(14, FontWeight.w700), // price
      bodyLarge: b(16, FontWeight.w400),
      bodyMedium: b(14, FontWeight.w400),
      bodySmall: b(13, FontWeight.w400),
      labelLarge: b(14, FontWeight.w700), // buttons
      labelMedium: b(12, FontWeight.w600, t.muted), // caption
      labelSmall: b(
        11,
        FontWeight.w700,
        t.muted,
      ), // meta: store name, tile label, badge
    );
  }

  static ThemeData _build(Brightness brightness, VendoraTokens t) {
    final scheme = ColorScheme(
      brightness: brightness,
      primary: t.primary,
      onPrimary: t.onPrimary,
      primaryContainer: t.soft,
      onPrimaryContainer: t.softFg,
      secondary: t.softFg,
      onSecondary: t.soft,
      secondaryContainer: t.soft,
      onSecondaryContainer: t.softFg,
      tertiary: t.hot,
      onTertiary: t.onHot,
      error: t.error,
      onError: brightness == Brightness.light ? Colors.white : t.bg,
      surface: t.card,
      onSurface: t.fg,
      onSurfaceVariant: t.muted,
      surfaceContainerHighest: t.soft,
      surfaceContainerLow: t.card,
      surfaceContainer: t.card,
      outline: t.line,
      outlineVariant: t.line,
      shadow: Colors.black,
      scrim: Colors.black,
      inverseSurface: t.fg,
      onInverseSurface: t.bg,
      inversePrimary: t.primary,
    );
    final text = _textTheme(t);
    RoundedRectangleBorder rr(double r, {BorderSide side = BorderSide.none}) =>
        RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(r),
          side: side,
        );
    OutlineInputBorder ob(Color c, [double w = 1]) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(t.radiusInput),
      borderSide: BorderSide(color: c, width: w),
    );
    final btnSize = WidgetStatePropertyAll(Size(64, t.minTouch));
    final btnShape = WidgetStatePropertyAll(rr(t.radiusButton));
    final btnText = WidgetStatePropertyAll(text.labelLarge);

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: t.bg,
      canvasColor: t.bg,
      cardColor: t.card,
      dividerColor: t.line,
      fontFamily: _body,
      textTheme: text,
      extensions: [t],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: VendoraSharedAxisBuilder(),
          // iOS keeps Cupertino: its edge swipe-back gesture must keep working.
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: t.bg,
        foregroundColor: t.fg,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: text.headlineSmall,
        iconTheme: IconThemeData(color: t.fg),
      ),
      cardTheme: CardThemeData(
        color: t.card,
        elevation: 0,
        margin: EdgeInsets.zero,
        // v2: no border; screens/widgets draw t.cardShadow themselves.
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shape: rr(t.radiusCard),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? t.soft : t.primary,
          ),
          foregroundColor: WidgetStateProperty.resolveWith(
            (s) => s.contains(WidgetState.disabled) ? t.muted : t.onPrimary,
          ),
          minimumSize: btnSize,
          shape: btnShape,
          elevation: const WidgetStatePropertyAll(0),
          textStyle: btnText,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll(t.primary),
          side: WidgetStatePropertyAll(BorderSide(color: t.line)),
          minimumSize: btnSize,
          shape: btnShape,
          textStyle: btnText,
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: ButtonStyle(
          foregroundColor: WidgetStatePropertyAll(t.primary),
          minimumSize: btnSize,
          shape: btnShape,
          textStyle: btnText,
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: t.card,
        border: ob(t.line),
        enabledBorder: ob(t.line),
        focusedBorder: ob(t.primary, 1.5),
        errorBorder: ob(t.error),
        focusedErrorBorder: ob(t.error, 1.5),
        disabledBorder: ob(t.line),
        labelStyle: text.bodyMedium!.copyWith(color: t.muted),
        hintStyle: text.bodyMedium!.copyWith(color: t.muted),
        errorStyle: text.labelMedium!.copyWith(color: t.error),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: t.card,
        selectedColor: t.soft,
        checkmarkColor: t.softFg,
        labelStyle: text.bodySmall,
        secondaryLabelStyle: text.bodySmall!.copyWith(color: t.softFg),
        side: BorderSide(color: t.line),
        shape: rr(t.radiusChip),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: t.card,
        elevation: 0,
        height: t.floatingBarHeight,
        surfaceTintColor: Colors.transparent,
        indicatorColor: t.soft,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (s) => text.labelSmall!.copyWith(
            color: s.contains(WidgetState.selected) ? t.softFg : t.muted,
          ),
        ),
        iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(
            size: 24,
            color: s.contains(WidgetState.selected) ? t.softFg : t.muted,
          ),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: t.fg,
        contentTextStyle: text.bodyMedium!.copyWith(color: t.bg),
        actionTextColor: t.bg,
        shape: rr(t.radiusInput),
        behavior: SnackBarBehavior.floating,
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: t.card,
        surfaceTintColor: Colors.transparent,
        modalBackgroundColor: t.card,
        showDragHandle: true,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(t.radiusSheet),
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: t.card,
        surfaceTintColor: Colors.transparent,
        shape: rr(t.radiusSheet),
        titleTextStyle: text.titleMedium,
        contentTextStyle: text.bodyMedium,
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: t.primary),
      dividerTheme: DividerThemeData(color: t.line, thickness: 1, space: 1),
    );
  }
}
