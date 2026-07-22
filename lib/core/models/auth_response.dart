class AuthResponse {
  final String? accessToken;
  final String? refreshToken;
  final String? role;
  final int? userId;
  final int? storeId;
  final String? email;
  final String? preferredTheme;
  final String? preferredLanguage;
  final bool requiresTwoFactor;
  final String? twoFactorPendingToken;

  AuthResponse({
    this.accessToken,
    this.refreshToken,
    this.role,
    this.userId,
    this.storeId,
    this.email,
    this.preferredTheme,
    this.preferredLanguage,
    this.requiresTwoFactor = false,
    this.twoFactorPendingToken,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      accessToken: json['accessToken'],
      refreshToken: json['refreshToken'],
      role: json['role'],
      userId: json['userId'],
      storeId: json['storeId'],
      email: json['email'],
      preferredTheme: json['preferredTheme'],
      preferredLanguage: json['preferredLanguage'],
      requiresTwoFactor: json['requiresTwoFactor'] ?? false,
      twoFactorPendingToken: json['twoFactorPendingToken'],
    );
  }
}

class UserMeta {
  final int userId;
  final String email;
  final String role;
  final int? storeId;

  UserMeta({
    required this.userId,
    required this.email,
    required this.role,
    this.storeId,
  });

  bool get isIndividual => role == 'INDIVIDUAL';
  bool get isCorporate => role == 'CORPORATE';
  bool get isAdmin => role == 'ADMIN';
}
