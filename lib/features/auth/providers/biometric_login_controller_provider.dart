import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/biometric_login_service_provider.dart';
import '../../../core/auth/session_provider.dart';
import '../../../core/captcha/captcha_config.dart';
import '../models/login_failure.dart';
import 'auth_repository_provider.dart';

/// Mutación de "ingresar con huella/rostro" — un provider por operación de servidor (ver
/// `.agents/rules/flutter-architecture.md`), mismo `AsyncValue<void>` que `LoginController` para
/// que `login_screen.dart` pueda reusar el mismo patrón de `ref.listen` (loading → éxito navega).
class BiometricLoginController extends AsyncNotifier<void> {
  /// Desafío del segundo factor: la biometría repite el login con contraseña, así que una cuenta
  /// con MFA también tiene que completarlo.
  String? mfaToken;

  @override
  FutureOr<void> build() {}

  /// [localizedReason] viene del widget (necesita `AppLocalizations.of(context)`, no accesible
  /// desde acá) y es el texto que el prompt nativo de `local_auth` le muestra al usuario.
  ///
  /// Si el usuario cancela el prompt biométrico, el estado NUNCA pasa por loading — así
  /// `ref.listen` (que navega en la transición loading→éxito) no confunde un cancelado con un
  /// login exitoso ni con un error real.
  ///
  /// [captcha] se pide después de la biometría (el token es de un solo uso y de vida corta); si el
  /// usuario cancela el desafío, tampoco hay transición de estado. Ante un `CAPTCHA_REQUIRED` se
  /// vuelve a pedir una vez, sin repetir la biometría.
  Future<void> submit({
    required String localizedReason,
    Future<CaptchaOutcome> Function({bool rejected})? captcha,
  }) async {
    final approved = await ref
        .read(biometricLoginServiceProvider)
        .authenticate(localizedReason: localizedReason);
    if (!approved) return;

    final outcome = await captcha?.call() ?? const CaptchaPassed(null);
    if (outcome is! CaptchaPassed) return;

    await _login(outcome.token);

    if (captcha == null || state.error is! CaptchaRequiredFailure) return;
    final retry = await captcha(rejected: true);
    if (retry is CaptchaPassed && retry.token != null) {
      await _login(retry.token);
    }
  }

  Future<void> _login(String? captchaToken) async {
    mfaToken = null;
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final repository = ref.read(authRepositoryProvider);
      final credentials = await repository.readBiometricCredentials();
      if (credentials == null) {
        // No debería pasar: el botón biométrico solo se muestra si hay credenciales guardadas
        // (ver `biometricLoginAvailableProvider`). Defensivo, no un estado alcanzable desde la UI.
        throw const InvalidCredentialsFailure();
      }

      final result = await repository.login(
        email: credentials.email,
        password: credentials.password,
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

final biometricLoginControllerProvider =
    AsyncNotifierProvider<BiometricLoginController, void>(
  BiometricLoginController.new,
);
