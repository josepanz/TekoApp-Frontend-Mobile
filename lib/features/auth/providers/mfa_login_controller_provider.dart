import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/session_provider.dart';
import '../models/login_failure.dart';
import 'auth_repository_provider.dart';

/// Segundo paso del login con MFA. `autoDispose`: el error de un intento no sobrevive a la
/// pantalla.
class MfaLoginController extends AutoDisposeAsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> submit({
    required String mfaToken,
    String? code,
    String? recoveryCode,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final result = await ref.read(authRepositoryProvider).loginWithMfa(
            mfaToken: mfaToken,
            code: code,
            recoveryCode: recoveryCode,
          );
      if (!result.success) {
        throw const ServiceUnavailableFailure();
      }
      await ref.read(sessionProvider.notifier).refreshAfterLogin();
    });
  }
}

final mfaLoginControllerProvider =
    AsyncNotifierProvider.autoDispose<MfaLoginController, void>(
  MfaLoginController.new,
);
