/// Errores de la administración del MFA (`/auth/mfa/*`).
sealed class MfaFailure implements Exception {
  const MfaFailure();
}

/// 400 `MFA_INVALID_CREDENTIALS`: contraseña o código incorrectos (el backend no distingue).
class MfaInvalidCredentialsFailure extends MfaFailure {
  const MfaInvalidCredentialsFailure();
}

/// 400 `MFA_INVALID_CODE`.
class MfaWrongCodeFailure extends MfaFailure {
  const MfaWrongCodeFailure();
}

/// 409 `MFA_ALREADY_ENABLED`.
class MfaAlreadyEnabledFailure extends MfaFailure {
  const MfaAlreadyEnabledFailure();
}

/// 409 `MFA_NOT_PENDING`: no hay un alta en curso, hay que empezar de nuevo.
class MfaNotPendingFailure extends MfaFailure {
  const MfaNotPendingFailure();
}

/// 409 `MFA_NOT_ENABLED`.
class MfaNotEnabledFailure extends MfaFailure {
  const MfaNotEnabledFailure();
}

/// 429, por `MFA_TOO_MANY_ATTEMPTS` o por el límite general de pedidos.
class MfaTooManyAttemptsFailure extends MfaFailure {
  const MfaTooManyAttemptsFailure({this.retryAfter});

  final Duration? retryAfter;

  /// Minutos de espera redondeados hacia arriba (mínimo 1); `null` si se desconoce.
  int? get retryAfterMinutes {
    final wait = retryAfter;
    if (wait == null) return null;
    final minutes = (wait.inSeconds / 60).ceil();
    return minutes < 1 ? 1 : minutes;
  }
}

/// 503 `MFA_UNAVAILABLE`: el servidor no tiene configurado el MFA.
class MfaUnavailableFailure extends MfaFailure {
  const MfaUnavailableFailure();
}

class MfaNoConnectionFailure extends MfaFailure {
  const MfaNoConnectionFailure();
}

class MfaServiceFailure extends MfaFailure {
  const MfaServiceFailure();
}
