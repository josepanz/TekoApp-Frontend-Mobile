import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/session_provider.dart';
import '../models/login_failure.dart';
import 'auth_repository_provider.dart';

/// Mutación de login — un provider por operación de servidor (ver
/// `.agents/rules/flutter-architecture.md`). `AsyncValue<void>` porque la pantalla solo necesita
/// saber loading/error/éxito; los datos de sesión en sí viven en `sessionProvider`.
class LoginController extends AsyncNotifier<void> {
  /// Desafío del segundo factor del último envío; `null` si la cuenta no lo pide.
  String? mfaToken;

  @override
  FutureOr<void> build() {}

  Future<void> submit({
    required String email,
    required String password,
    String? captchaToken,
  }) async {
    mfaToken = null;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final result = await ref.read(authRepositoryProvider).login(
            email: email,
            password: password,
            captchaToken: captchaToken,
          );

      mfaToken = result.mfaToken;
      if (mfaToken != null) return;

      if (!result.success) {
        throw const InvalidCredentialsFailure();
      }

      await ref.read(sessionProvider.notifier).refreshAfterLogin();
    });
  }
}

final loginControllerProvider = AsyncNotifierProvider<LoginController, void>(
  LoginController.new,
);
