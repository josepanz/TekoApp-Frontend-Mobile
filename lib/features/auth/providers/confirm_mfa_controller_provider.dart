import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'mfa_repository_provider.dart';
import 'mfa_status_provider.dart';

/// Confirma el alta con el primer código; el estado son los códigos de recuperación.
class ConfirmMfaController extends AutoDisposeAsyncNotifier<List<String>?> {
  @override
  FutureOr<List<String>?> build() => null;

  Future<void> submit({required String code}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(mfaRepositoryProvider).confirm(code: code),
    );
    if (!state.hasError) ref.invalidate(mfaStatusProvider);
  }
}

final confirmMfaControllerProvider =
    AsyncNotifierProvider.autoDispose<ConfirmMfaController, List<String>?>(
  ConfirmMfaController.new,
);
