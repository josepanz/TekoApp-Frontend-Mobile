import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/session_failure.dart';
import 'sessions_provider.dart';
import 'sessions_repository_provider.dart';

/// Cierra una sesión de otro dispositivo. La lista se vuelve a pedir si se cerró o si el backend
/// dice que ya no estaba activa.
class RevokeSessionController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> submit(String id) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(sessionsRepositoryProvider).revokeSession(id),
    );
    if (!state.hasError || state.error is SessionNotFoundFailure) {
      ref.invalidate(sessionsProvider);
    }
  }
}

final revokeSessionControllerProvider =
    AsyncNotifierProvider<RevokeSessionController, void>(
  RevokeSessionController.new,
);
