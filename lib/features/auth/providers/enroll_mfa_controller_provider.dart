import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/mfa_status.dart';
import 'mfa_repository_provider.dart';

/// Primer paso del alta: con la contraseña se obtiene el secreto a cargar en la autenticadora.
class EnrollMfaController extends AutoDisposeAsyncNotifier<MfaEnrollment?> {
  @override
  FutureOr<MfaEnrollment?> build() => null;

  Future<void> submit({required String password}) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(
      () => ref.read(mfaRepositoryProvider).enroll(password: password),
    );
  }
}

final enrollMfaControllerProvider =
    AsyncNotifierProvider.autoDispose<EnrollMfaController, MfaEnrollment?>(
  EnrollMfaController.new,
);
