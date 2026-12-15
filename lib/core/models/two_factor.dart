/// `GET /api/users/2fa/status`.
class TwoFactorStatus {
  final bool enabled;
  final int recoveryCodesLeft;

  const TwoFactorStatus({required this.enabled, this.recoveryCodesLeft = 0});

  factory TwoFactorStatus.fromJson(Map<String, dynamic> json) =>
      TwoFactorStatus(
        enabled: json['enabled'] == true,
        recoveryCodesLeft: (json['recoveryCodesLeft'] as num?)?.toInt() ?? 0,
      );
}

/// `GET /api/users/2fa/setup`: [qrImageUrl] is a `data:image/png;base64,` URI.
class TwoFactorSetup {
  final String qrImageUrl;
  final String secret;

  const TwoFactorSetup({required this.qrImageUrl, required this.secret});

  factory TwoFactorSetup.fromJson(Map<String, dynamic> json) => TwoFactorSetup(
    qrImageUrl: json['qrImageUrl'] as String? ?? '',
    secret: json['secret'] as String? ?? '',
  );
}
