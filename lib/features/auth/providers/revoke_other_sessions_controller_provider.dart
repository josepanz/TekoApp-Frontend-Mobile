import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'sessions_provider.dart';
import 'sessions_repository_provider.dart';

/// Cierra todas las sesiones menos la de este dispositivo. El estado guarda cuántas se cerraron.
class RevokeOtherSessionsController extends AsyncNotifier<int?> {
  @override
  FutureOr<int?> build() => null;

  Future<void> submit() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard<int?>(
      () => ref.read(sessionsRepositoryProvider).revokeOtherSessions(),
    );
    if (!state.hasError) ref.invalidate(sessionsProvider);
  }
}

final revokeOtherSessionsControllerProvider =
    AsyncNotifierProvider<RevokeOtherSessionsController, int?>(
  RevokeOtherSessionsController.new,
);
