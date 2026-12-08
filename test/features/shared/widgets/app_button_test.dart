import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/features/shared/widgets/app_button.dart';
import 'package:vendora_mobile/features/shared/widgets/app_text_field.dart';
import 'test_app.dart';

void main() {
  testWidgets('AppButton tap, min 48 high', (t) async {
    var taps = 0;
    await t.pumpWidget(
      wrapApp(
        Center(
          child: AppButton(label: 'Go', onPressed: () => taps++),
        ),
      ),
    );
    expect(t.getSize(find.byType(AppButton)).height, greaterThanOrEqualTo(48));
    await t.tap(find.text('Go'));
    expect(taps, 1);
  });

  testWidgets('AppButton loading shows spinner and disables', (t) async {
    var taps = 0;
    await t.pumpWidget(
      wrapApp(
        Center(
          child: AppButton(label: 'Go', loading: true, onPressed: () => taps++),
        ),
      ),
    );
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await t.tap(find.byType(AppButton), warnIfMissed: false);
    expect(taps, 0);
  });

  testWidgets('AppButton expanded fills width', (t) async {
    await t.pumpWidget(
      wrapApp(
        Center(
          child: AppButton(label: 'Go', expanded: true, onPressed: () {}),
        ),
      ),
    );
    expect(t.getSize(find.byType(AppButton)).width, 800);
  });

  testWidgets('AppButton variants render the right button type', (t) async {
    for (final (v, type) in [
      (AppButtonVariant.primary, FilledButton),
      (AppButtonVariant.secondary, OutlinedButton),
      (AppButtonVariant.text, TextButton),
      (AppButtonVariant.destructive, FilledButton),
    ]) {
      await t.pumpWidget(
        wrapApp(
          Center(
            child: AppButton(label: 'x', variant: v, onPressed: () {}),
          ),
        ),
      );
      expect(find.byType(type), findsOneWidget);
    }
  });

  testWidgets('AppButton disabled when onPressed null', (t) async {
    await t.pumpWidget(
      wrapApp(const Center(child: AppButton(label: 'x', onPressed: null))),
    );
    expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
  });

  testWidgets('AppTextField label above, error below', (t) async {
    await t.pumpWidget(
      wrapApp(const AppTextField(label: 'Email', errorText: 'Invalid email')),
    );
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('Invalid email'), findsOneWidget);
    expect(
      t.getTopLeft(find.text('Email')).dy,
      lessThan(t.getTopLeft(find.byType(TextField)).dy),
    );
    expect(
      t.getTopLeft(find.text('Invalid email')).dy,
      greaterThan(t.getTopLeft(find.byType(TextField)).dy),
    );
  });

  testWidgets('AppTextField obscure toggle with tooltip', (t) async {
    await t.pumpWidget(
      wrapApp(
        const AppTextField(
          label: 'Password',
          obscure: true,
          toggleTooltip: 'Show password',
        ),
      ),
    );
    expect(t.widget<TextField>(find.byType(TextField)).obscureText, isTrue);
    expect(find.byTooltip('Show password'), findsOneWidget);
    await t.tap(find.byTooltip('Show password'));
    await t.pump();
    expect(t.widget<TextField>(find.byType(TextField)).obscureText, isFalse);
  });
}
