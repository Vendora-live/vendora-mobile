import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vendora_mobile/core/utils/image_url.dart';
import 'package:vendora_mobile/features/shared/widgets/app_image.dart';
import 'test_app.dart';

const _asset = 'assets/images/categories/cat-electronics.jfif';

void main() {
  testWidgets('asset source renders Image.asset', (t) async {
    await t.pumpWidget(
      wrapApp(
        const AppImage(source: AssetImageSource(_asset), width: 80, height: 80),
      ),
    );
    expect(find.byType(Image), findsOneWidget);
  });

  testWidgets('none source with fallbackAsset renders the asset', (t) async {
    await t.pumpWidget(
      wrapApp(
        const AppImage(
          source: NoImageSource(),
          fallbackAsset: _asset,
          width: 80,
          height: 80,
        ),
      ),
    );
    expect(find.byType(Image), findsOneWidget);
    expect(find.byIcon(Icons.image_not_supported_outlined), findsNothing);
  });

  testWidgets('none source without fallback shows neutral icon', (t) async {
    await t.pumpWidget(
      wrapApp(const AppImage(source: NoImageSource(), width: 80, height: 80)),
    );
    expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
  });

  testWidgets('broken asset falls back to neutral icon', (t) async {
    await t.pumpWidget(
      wrapApp(
        const AppImage(
          source: AssetImageSource('assets/nope.png'),
          width: 80,
          height: 80,
        ),
      ),
    );
    await t.pump();
    expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
  });

  testWidgets('network source uses CachedNetworkImage with error fallback', (
    t,
  ) async {
    await t.pumpWidget(
      wrapApp(
        const AppImage(
          source: NetworkImageSource('http://x.test/a.jpg'),
          width: 80,
          height: 80,
        ),
      ),
    );
    final w = t.widget<CachedNetworkImage>(find.byType(CachedNetworkImage));
    expect(w.imageUrl, 'http://x.test/a.jpg');
    final ctx = t.element(find.byType(CachedNetworkImage));
    final err = w.errorWidget!(ctx, 'u', Exception('404'));
    await t.pumpWidget(wrapApp(err));
    expect(find.byIcon(Icons.image_not_supported_outlined), findsOneWidget);
  });
}
