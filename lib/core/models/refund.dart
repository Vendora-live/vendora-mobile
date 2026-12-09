// ignore_for_file: constant_identifier_names -- names must match the backend's UPPER_CASE status strings (JSON parsing and i18n keys).

enum RefundStatus {
  PENDING,
  APPROVED,
  REJECTED,
  REFUNDED,
  FAILED;

  static RefundStatus fromString(String? value) => RefundStatus.values
      .firstWhere((e) => e.name == value, orElse: () => RefundStatus.PENDING);
}

/// Backend `DtoRefundResponse`.
class RefundRequest {
  final int id;
  final int orderItemId;
  final String productName;
  final int? subOrderId;
  final int? masterOrderId;
  final String storeName;
  final String reason;
  final RefundStatus status;
  final String? rejectionReason;
  final double refundAmount;

  /// Masked buyer name from the backend; null when absent.
  final String? customerName;
  final DateTime? createdAt;

  const RefundRequest({
    required this.id,
    required this.orderItemId,
    required this.productName,
    this.subOrderId,
    this.masterOrderId,
    required this.storeName,
    required this.reason,
    required this.status,
    this.rejectionReason,
    required this.refundAmount,
    this.customerName,
    this.createdAt,
  });

  factory RefundRequest.fromJson(Map<String, dynamic> json) => RefundRequest(
    id: json['id'] as int? ?? 0,
    orderItemId: json['orderItemId'] as int,
    productName: json['productName']?.toString() ?? '',
    subOrderId: (json['subOrderId'] as num?)?.toInt(),
    masterOrderId: (json['masterOrderId'] as num?)?.toInt(),
    storeName: json['storeName']?.toString() ?? '',
    reason: json['reason']?.toString() ?? '',
    status: RefundStatus.fromString(json['status']?.toString()),
    rejectionReason: json['rejectionReason']?.toString(),
    refundAmount: (json['refundAmount'] as num? ?? 0).toDouble(),
    customerName: json['customerName']?.toString(),
    createdAt: DateTime.tryParse('${json['createdAt'] ?? ''}'),
  );
}
