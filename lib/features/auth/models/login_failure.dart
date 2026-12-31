/// Los 3 estados de error del login que la UI debe distinguir (ver
/// `openspec/changes/0002-auth-and-design-system.md` y `openspec/specs/auth-and-session.md`) — nunca
/// colapsar 401 con 5xx/sin-conexión ("credenciales inválidas" es un mensaje de seguridad
/// deliberadamente genérico, no aplica a fallas de red o del servidor).
sealed class LoginFailure implements Exception {
  const LoginFailure();
}

/// 401 — credenciales rechazadas, incluida la cuenta sin contraseña o sin correo verificado. Nunca
/// distinguir la causa.
class InvalidCredentialsFailure extends LoginFailure {
  const InvalidCredentialsFailure();
}

/// Error de red (sin conexión, timeout) — el dispositivo no llegó a hablar con el servidor.
class NoConnectionFailure extends LoginFailure {
  const NoConnectionFailure();
}

/// El servidor respondió pero con un error (5xx) — llegó al backend, pero algo falló ahí.
class ServiceUnavailableFailure extends LoginFailure {
  const ServiceUnavailableFailure();
}

/// 429 `ACCOUNT_TEMPORARILY_LOCKED` (DEF-BE-070) — demasiados intentos fallidos consecutivos; el
/// backend bloquea el login un tiempo (5 min, se duplica en cada bloqueo sucesivo) y avisa al
/// dueño por email. [retryAfter] es `null` si el backend no informó cuánto falta.
class AccountLockedFailure extends LoginFailure {
  const AccountLockedFailure({this.retryAfter, this.lockedUntil});

  final Duration? retryAfter;
  final DateTime? lockedUntil;

  /// Minutos de espera redondeados hacia arriba (mínimo 1); `null` si se desconoce.
  int? get retryAfterMinutes {
    final wait = retryAfter;
    if (wait == null) return null;
    final minutes = (wait.inSeconds / 60).ceil();
    return minutes < 1 ? 1 : minutes;
  }
}

/// 401 `USER_BLOCKED` — bloqueo administrativo de la cuenta (no se levanta esperando).
class AccountBlockedFailure extends LoginFailure {
  const AccountBlockedFailure();
}

/// 429 sin `ACCOUNT_TEMPORARILY_LOCKED` — límite general de pedidos (rate limit del servidor), no
/// un bloqueo de la cuenta: no se avisa por email ni hay que revisar el correo. [retryAfter] sale
/// del header `Retry-After` (o `details.retryAfter`) y es `null` si no vino.
class RateLimitedFailure extends LoginFailure {
  const RateLimitedFailure({this.retryAfter});

  final Duration? retryAfter;

  /// Segundos de espera redondeados hacia arriba (mínimo 1); `null` si se desconoce.
  int? get retryAfterSeconds {
    final wait = retryAfter;
    if (wait == null) return null;
    final seconds = wait.inSeconds;
    return seconds < 1 ? 1 : seconds;
  }
}

/// 403 `CAPTCHA_REQUIRED` — faltó la verificación de seguridad o el token ya no vale (un solo uso).
class CaptchaRequiredFailure extends LoginFailure {
  const CaptchaRequiredFailure();
}

/// 503 `CAPTCHA_UNAVAILABLE` — el backend no pudo verificar el captcha.
class CaptchaUnavailableFailure extends LoginFailure {
  const CaptchaUnavailableFailure();
}

/// 401 `MFA_INVALID_CODE` — segundo factor incorrecto; el desafío sigue vigente.
class MfaInvalidCodeFailure extends LoginFailure {
  const MfaInvalidCodeFailure();
}

/// 401 `MFA_CHALLENGE_EXPIRED` — hay que volver al paso de correo y contraseña.
class MfaChallengeExpiredFailure extends LoginFailure {
  const MfaChallengeExpiredFailure();
}
