/// Errores de las operaciones de disputas. Las reglas de negocio del backend (pago no disputable,
/// no es parte del pago, ya hay una disputa activa, ya la tomó el staff) viajan con mensaje propio
/// ya traducido, que la UI muestra tal cual cuando existe.
sealed class DisputeFailure implements Exception {
  const DisputeFailure();
}

/// 4xx (salvo 409) — validación (descripción corta) o regla rechazada (400 pago no disputable,
/// 403 no es parte del pago, 404).
class DisputeValidationFailure extends DisputeFailure {
  const DisputeValidationFailure(this.backendMessage);

  final String? backendMessage;
}

/// 409 — ya existe una disputa activa para el pago, o el staff ya la tomó (no se puede retirar).
class DisputeConflictFailure extends DisputeFailure {
  const DisputeConflictFailure(this.backendMessage);

  final String? backendMessage;
}

/// 5xx o sin conexión.
class DisputeServiceUnavailableFailure extends DisputeFailure {
  const DisputeServiceUnavailableFailure();
}
