import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:vendora_mobile/core/models/shipment.dart';
import 'package:vendora_mobile/core/services/shipment_service.dart';
import 'package:vendora_mobile/features/individual/tracking/tracking_providers.dart';

import '../../../support/signed_in.dart';

class MockShipmentService extends Mock implements ShipmentService {}

const _s = Shipment(
  id: 1,
  trackingNumber: 'FRK-1',
  warehouse: 'W',
  mode: 'STANDARD',
  status: ShipmentStatus.IN_TRANSIT,
);

void main() {
  late MockShipmentService service;
  late ProviderContainer container;

  setUp(() {
    service = MockShipmentService();
    container = ProviderContainer(
      overrides: [
        ...signedInOverrides(),
        shipmentServiceProvider.overrideWithValue(service),
      ],
    );
  });
  tearDown(() => container.dispose());

  // Auto-dispose providers need a listener to stay alive while awaited.
  Future<Shipment?> load(AutoDisposeFutureProvider<Shipment?> p) {
    container.listen(p, (_, _) {});
    return container.read(p.future);
  }

  test('shipmentByOrderProvider reads the sub-order shipment', () async {
    when(() => service.getByOrder(7)).thenAnswer((_) async => _s);
    expect(await load(shipmentByOrderProvider(7)), _s);
  });

  test('shipmentByOrderProvider yields null when not shipped yet', () async {
    when(() => service.getByOrder(7)).thenAnswer((_) async => null);
    expect(await load(shipmentByOrderProvider(7)), isNull);
  });

  test('trackingProvider looks the number up', () async {
    when(() => service.track('FRK-1')).thenAnswer((_) async => _s);
    expect(await load(trackingProvider('FRK-1')), _s);
  });
}
