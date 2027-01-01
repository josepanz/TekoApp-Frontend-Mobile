import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'mfa_repository_provider.dart';
import 'mfa_status_provider.dart';

class RegenerateRecoveryCodesController
    extends AutoDisposeAsyncNotifier<List<String>?> {
  @override
  FutureOr<List<String>?> build() => null;

  Future<void> submit({required String code}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(mfaRepositoryProvider).regenerateRecoveryCodes(code: code),
    );
    if (!state.hasError) ref.invalidate(mfaStatusProvider);
  }
}

final regenerateRecoveryCodesControllerProvider = AsyncNotifierProvider
    .autoDispose<RegenerateRecoveryCodesController, List<String>?>(
  RegenerateRecoveryCodesController.new,
);
