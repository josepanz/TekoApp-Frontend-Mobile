/// El usuario rechazó (o cerró) la pantalla de aceptación del deslinde de responsabilidad por
/// contenido antes de crear un servicio o una calificación — no se hizo el `POST`. Ver
/// `userContentConsentPreflightProvider`.
class ConsentDeclinedFailure implements Exception {
  const ConsentDeclinedFailure();
}
