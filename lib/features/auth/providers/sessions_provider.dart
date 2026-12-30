import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/auth_session.dart';
import 'sessions_repository_provider.dart';

/// Sesiones activas. `autoDispose`: cada visita a la pantalla las pide de nuevo y no queda la
/// lista de otra cuenta en memoria.
final sessionsProvider = FutureProvider.autoDispose<List<AuthSession>>(
  (ref) => ref.watch(sessionsRepositoryProvider).fetchSessions(),
);
