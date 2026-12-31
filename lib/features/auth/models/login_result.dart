/// Resultado de `AuthRepository.login()` — espejo de `LoginUserResponseDTO` del backend, sin
/// `refreshToken` (nunca viaja en el body, solo como cookie httpOnly, ver
/// `openspec/decisions.md`).
class LoginResult {
  const LoginResult({
    required this.success,
    this.accessToken,
    this.mfaToken,
  });

  final bool success;
  final String? accessToken;

  /// Desafío del segundo factor; si viene, todavía no hay sesión.
  final String? mfaToken;
}
