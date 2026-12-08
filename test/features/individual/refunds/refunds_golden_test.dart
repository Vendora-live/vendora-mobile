import 'package:alchemist/alchemist.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart'; // ignore: depend_on_referenced_packages
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/api_response.dart';
import 'package:vendora_mobile/core/models/order.dart';
import 'package:vendora_mobile/core/models/refund.dart';
import 'package:vendora_mobile/core/models/shipment.dart';
import 'package:vendora_mobile/core/services/refund_service.dart';
import 'package:vendora_mobile/core/services/shipment_service.dart';
import 'package:vendora_mobile/core/theme/app_theme.dart';
import 'package:vendora_mobile/features/individual/refunds/refunds_screen.dart';
import 'package:vendora_mobile/features/individual/tracking/track_package_screen.dart';
import 'package:vendora_mobile/features/individual/tracking/tracking_screen.dart';
import 'package:vendora_mobile/features/shared/sheets/refund_sheet.dart';

import '../../../support/signed_in.dart';
import '../../../support/goldens.dart';

class MockRefundService extends Mock implements RefundService {}

class MockShipmentService extends Mock implements ShipmentService {}

RefundRequest _r(int id, RefundStatus s, {String? rejection}) => RefundRequest(
  id: id,
  orderItemId: id,
  productName: [
    'Wireless Headphones',
    'Linen Shirt',
    'Ceramic Mug Set',
  ][id % 3],
  storeName: 'TeknoMarket',
  masterOrderId: 820 + id,
  reason: 'Strap broke on the first day.',
  status: s,
  rejectionReason: rejection,
  refundAmount: 199.5 * id,
);

Widget _screen(
  Widget screen,
  ThemeData theme, {
  required List<Override> overrides,
}) => ProviderScope(
  overrides: [...signedInOverrides(), ...overrides],
  child: MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: theme,
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    supportedLocales: const [Locale('en'), Locale('tr')],
    home: screen,
  ),
);

void _golden(String name, Widget screen, List<Override> Function() overrides) {
  goldenTest(
    skip: skipGoldens,
    name,
    fileName: name,
    pumpBeforeTest: (t) async {
      await precacheImages(t);
      await t.pumpAndSettle();
    },
    builder: () {
      final o = overrides();
      return GoldenTestGroup(
        scenarioConstraints: const BoxConstraints(
          maxWidth: 360,
          maxHeight: 640,
        ),
        children: [
          for (final t in [('light', AppTheme.light), ('dark', AppTheme.dark)])
            GoldenTestScenario(
              name: t.$1,
              child: SizedBox(
                width: 360,
                height: 640,
                child: _screen(screen, t.$2, overrides: o),
              ),
            ),
        ],
      );
    },
  );
}

void main() {
  _golden('refunds_list', const RefundsScreen(), () {
    final s = MockRefundService();
    when(() => s.getMyRefunds(page: 0)).thenAnswer(
      (_) async => PageableResponse(
        content: [
          _r(1, RefundStatus.PENDING),
          _r(2, RefundStatus.REJECTED, rejection: 'Item came back used.'),
          _r(3, RefundStatus.REFUNDED),
        ],
        totalPages: 1,
        totalElements: 3,
        pageNumber: 0,
      ),
    );
    return [refundServiceProvider.overrideWithValue(s)];
  });

  _golden(
    'tracking_in_transit',
    const TrackingScreen(trackingNumber: 'FRK-1F0B77D2'),
    () {
      final s = MockShipmentService();
      when(() => s.track('FRK-1F0B77D2')).thenAnswer(
        (_) async => Shipment(
          id: 1,
          trackingNumber: 'FRK-1F0B77D2',
          warehouse: 'Istanbul',
          mode: 'STANDARD',
          status: ShipmentStatus.IN_TRANSIT,
          estimatedDeliveryDate: DateTime(2026, 12, 8),
        ),
      );
      return [shipmentServiceProvider.overrideWithValue(s)];
    },
  );

  _golden(
    'tracking_returned',
    const TrackingScreen(trackingNumber: 'FRK-9'),
    () {
      final s = MockShipmentService();
      when(() => s.track('FRK-9')).thenAnswer(
        (_) async => const Shipment(
          id: 2,
          trackingNumber: 'FRK-9',
          warehouse: 'Ankara',
          mode: 'EXPRESS',
          status: ShipmentStatus.RETURNED,
        ),
      );
      return [shipmentServiceProvider.overrideWithValue(s)];
    },
  );

  _golden('track_package', const TrackPackageScreen(), () => []);

  _golden(
    'refund_sheet',
    Scaffold(
      body: Align(
        alignment: Alignment.bottomCenter,
        child: RefundSheetBody(
          item: OrderItem(
            id: 11,
            productId: 7,
            productName: 'Wireless Headphones ANC Pro',
            price: 1249.9,
            quantity: 1,
          ),
        ),
      ),
    ),
    () => [],
  );
}
