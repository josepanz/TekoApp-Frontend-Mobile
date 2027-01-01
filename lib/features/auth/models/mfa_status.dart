/// Estado de la verificación en dos pasos de la cuenta (`GET /auth/mfa`).
class MfaStatus {
  const MfaStatus({
    required this.enabled,
    required this.recoveryCodesRemaining,
    this.enabledAt,
  });

  factory MfaStatus.fromJson(Map<String, dynamic> json) {
    final enabledAt = json['enabledAt'] as String?;
    return MfaStatus(
      enabled: json['enabled'] as bool,
      enabledAt: enabledAt == null ? null : DateTime.parse(enabledAt),
      recoveryCodesRemaining: json['recoveryCodesRemaining'] as int,
    );
  }

  final bool enabled;
  final DateTime? enabledAt;
  final int recoveryCodesRemaining;
}

/// Alta pendiente de confirmar (`POST /auth/mfa/enroll`). [secret] es la clave para cargar a
/// mano y [otpauthUri] la que va en el QR.
class MfaEnrollment {
  const MfaEnrollment({required this.secret, required this.otpauthUri});

  factory MfaEnrollment.fromJson(Map<String, dynamic> json) {
    return MfaEnrollment(
      secret: json['secret'] as String,
      otpauthUri: json['otpauthUri'] as String,
    );
  }

  final String secret;
  final String otpauthUri;
}
