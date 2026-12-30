/// Errores de la pantalla de sesiones activas (ver `specs/auth-and-session.md`).
sealed class SessionFailure implements Exception {
  const SessionFailure();
}

/// 404 al cerrar una sesión: ya no existe o no es del usuario.
class SessionNotFoundFailure extends SessionFailure {
  const SessionNotFoundFailure();
}

/// 409 `CURRENT_SESSION_UNKNOWN`: el token es anterior a las sesiones por dispositivo y el backend
/// no sabe cuál sesión conservar.
class CurrentSessionUnknownFailure extends SessionFailure {
  const CurrentSessionUnknownFailure();
}

class SessionServiceFailure extends SessionFailure {
  const SessionServiceFailure();
}

class SessionNoConnectionFailure extends SessionFailure {
  const SessionNoConnectionFailure();
}
