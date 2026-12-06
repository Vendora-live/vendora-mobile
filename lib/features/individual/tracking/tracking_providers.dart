import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/models/shipment.dart';
import '../../../core/services/shipment_service.dart';
import '../../shared/providers/auth_provider.dart';

/// Shipment of a sub-order; null means "not shipped yet" (not an error).
final shipmentByOrderProvider = FutureProvider.autoDispose
    .family<Shipment?, int>((ref, subOrderId) {
      ref.watch(authProvider.select((u) => u?.userId));
      return ref.read(shipmentServiceProvider).getByOrder(subOrderId);
    });

/// Public tracking by number; null means the number is unknown.
final trackingProvider = FutureProvider.autoDispose.family<Shipment?, String>(
  (ref, trackingNumber) =>
      ref.read(shipmentServiceProvider).track(trackingNumber),
);
