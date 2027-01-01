import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'auth_repository_provider.dart';

/// Mutación de registro — un provider por operación de servidor (ver
/// `.agents/rules/flutter-architecture.md`). No inicia sesión automáticamente: el backend no dice
/// si el correo era nuevo, así que la app solo pide revisar el correo y vuelve a `/login`.
class RegisterController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> submit({
    required String firstName,
    required String lastName,
    required String email,
    required String phoneNumber,
    required String password,
    required String confirmPassword,
    required bool acceptTerms,
    String? captchaToken,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(authRepositoryProvider).register(
            firstName: firstName,
            lastName: lastName,
            email: email,
            phoneNumber: phoneNumber,
            password: password,
            confirmPassword: confirmPassword,
            acceptTerms: acceptTerms,
            captchaToken: captchaToken,
          );
    });
  }
}

final registerControllerProvider =
    AsyncNotifierProvider<RegisterController, void>(RegisterController.new);
