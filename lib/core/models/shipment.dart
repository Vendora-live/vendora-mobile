// ignore_for_file: constant_identifier_names -- names must match the backend's UPPER_CASE status strings (JSON parsing and i18n keys).

enum ShipmentStatus {
  PENDING,
  LABEL_CREATED,
  IN_TRANSIT,
  OUT_FOR_DELIVERY,
  DELIVERED,
  RETURNED,
  CANCELLED;

  static ShipmentStatus fromString(String? value) => ShipmentStatus.values
      .firstWhere((e) => e.name == value, orElse: () => ShipmentStatus.PENDING);

  /// Ends the normal flow without a delivery.
  bool get isTerminalFailure =>
      this == ShipmentStatus.RETURNED || this == ShipmentStatus.CANCELLED;
}

/// Backend `DtoShipment` (buyer view) and the slim public
/// `DtoShipmentTracking`: only the fields both carry are read, so the
/// delivery address is never kept.
class Shipment {
  final int id;
  final String trackingNumber;
  final String warehouse;
  final String mode;
  final ShipmentStatus status;
  final DateTime? estimatedDeliveryDate;

  const Shipment({
    required this.id,
    required this.trackingNumber,
    required this.warehouse,
    required this.mode,
    required this.status,
    this.estimatedDeliveryDate,
  });

  factory Shipment.fromJson(Map<String, dynamic> json) => Shipment(
    id: json['id'] as int? ?? 0,
    trackingNumber: json['trackingNumber']?.toString() ?? '',
    warehouse: json['warehouse']?.toString() ?? '',
    mode: json['mode']?.toString() ?? '',
    status: ShipmentStatus.fromString(json['status']?.toString()),
    estimatedDeliveryDate: DateTime.tryParse(
      json['estimatedDeliveryDate']?.toString() ?? '',
    ),
  );
}
