import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/auth/data/auth_repository.dart';
import '../../features/auth/models/scope_failure.dart';
import '../../features/auth/providers/auth_repository_provider.dart';
import 'session_expired_bridge.dart';
import 'session_state.dart';
import 'user_summary.dart';

/// Sesión real (ver `openspec/changes/0002-auth-and-design-system.md`) — antes placeholder
/// siempre-sin-sesión. Al construirse: si hay un `accessToken` guardado, llama `GET /auth/scope`
/// para traer datos frescos (nunca decodifica el JWT, ver `.agents/rules/auth.md`). Un 401 ya
/// intentó refrescar transparentemente vía `RefreshTokenInterceptor` — si `fetchScope()` todavía
/// lanza `SessionExpiredFailure` es porque el refresh también falló.
class SessionNotifier extends Notifier<SessionState> {
  @override
  SessionState build() {
    ref.read(sessionExpiredBridgeProvider).onExpired = _expireSession;
    _restoreSession();
    return const SessionUnknown();
  }

  Future<void> _restoreSession() async {
    final repository = ref.read(authRepositoryProvider);
    final accessToken = await repository.readAccessToken();
    if (accessToken == null) {
      state = const SessionUnauthenticated();
      return;
    }
    await _refreshScope(repository);
  }

  Future<void> _refreshScope(AuthRepository repository) async {
    try {
      final user = await repository.fetchScope();
      state = SessionAuthenticated(user);
    } on SessionExpiredFailure {
      await repository.clearSession();
      state = const SessionUnauthenticated();
    } on ScopeUnavailableFailure {
      state = const SessionServiceUnavailable();
    }
  }

  void setAuthenticated(UserSummary user) {
    state = SessionAuthenticated(user);
  }

  /// Llamar tras un `AuthRepository.login()` exitoso — `login()` no devuelve los datos de
  /// usuario, así que la sesión se resuelve pidiendo `GET /auth/scope` fresco (mismo camino que
  /// la restauración al abrir la app, ver `_refreshScope`).
  Future<void> refreshAfterLogin() =>
      _refreshScope(ref.read(authRepositoryProvider));

  /// Único logout pedido por el usuario: revoca la sesión en el backend y limpia la local.
  Future<void> logout() async {
    final repository = ref.read(authRepositoryProvider);
    await repository.revokeSession();
    await repository.clearSession();
    state = const SessionUnauthenticated();
  }

  /// El backend rechazó el refresh: la sesión ya no existe, así que no se llama a su logout.
  /// Mientras la sesión se está restaurando lo resuelve [_refreshScope].
  Future<void> _expireSession() async {
    if (state is! SessionAuthenticated) return;
    await ref.read(authRepositoryProvider).clearSession();
    state = const SessionUnauthenticated();
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, SessionState>(
  SessionNotifier.new,
);
