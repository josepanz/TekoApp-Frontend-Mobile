import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'mfa_repository_provider.dart';
import 'mfa_status_provider.dart';

class DisableMfaController extends AutoDisposeAsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> submit({
    required String password,
    String? code,
    String? recoveryCode,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(mfaRepositoryProvider).disable(
            password: password,
            code: code,
            recoveryCode: recoveryCode,
          ),
    );
    if (!state.hasError) ref.invalidate(mfaStatusProvider);
  }
}

final disableMfaControllerProvider =
    AsyncNotifierProvider.autoDispose<DisableMfaController, void>(
  DisableMfaController.new,
);
