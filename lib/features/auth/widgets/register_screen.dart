import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/captcha/captcha_config.dart';
import '../../../core/captcha/captcha_sheet.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/teko_toast.dart';
import '../../../shared/widgets/teko_gradient_background.dart';
import '../../../shared/widgets/teko_password_field.dart';
import '../models/register_failure.dart';
import '../providers/register_controller_provider.dart';

/// Registro público (`POST /onboarding`, ver `AuthRepository.register`). La confirmación es la
/// misma para un correo nuevo o ya registrado ("revisá tu correo") y no hay login automático.
class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneNumberController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  bool _acceptTerms = false;
  bool _acceptTermsTouched = false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _emailController.dispose();
    _phoneNumberController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  /// `true` mientras se consulta la configuración del captcha o el desafío está abierto.
  bool _preparingCaptcha = false;

  /// `true` solo mientras se lee la configuración del captcha (muestra el spinner).
  bool _loadingCaptcha = false;

  /// El desafío se reabre solo una vez por envío ante un `CAPTCHA_REQUIRED`.
  bool _captchaRetried = false;

  void _submit() {
    setState(() => _acceptTermsTouched = true);
    if (_formKey.currentState?.validate() != true || !_acceptTerms) return;
    _captchaRetried = false;
    unawaited(_send());
  }

  Future<void> _send({bool rejected = false}) async {
    if (_preparingCaptcha) return;
    setState(() => _preparingCaptcha = true);
    final outcome = await requestCaptcha(
      context,
      ref,
      CaptchaAction.register,
      rejected: rejected,
      onLoading: (loading) => setState(() => _loadingCaptcha = loading),
    );
    if (!mounted) return;
    setState(() => _preparingCaptcha = false);
    if (outcome is! CaptchaPassed) return;
    // Sin token no hay nada distinto para reintentar tras un rechazo.
    if (rejected && outcome.token == null) return;
    await ref.read(registerControllerProvider.notifier).submit(
          firstName: _firstNameController.text.trim(),
          lastName: _lastNameController.text.trim(),
          email: _emailController.text.trim(),
          phoneNumber: _phoneNumberController.text.trim(),
          password: _passwordController.text,
          confirmPassword: _confirmPasswordController.text,
          acceptTerms: _acceptTerms,
          captchaToken: outcome.token,
        );
  }

  String _errorMessage(AppLocalizations l10n, Object? error) {
    return switch (error) {
      RegisterNoConnectionFailure() => l10n.registerErrorNoConnection,
      RegisterCaptchaRequiredFailure() => l10n.captchaErrorRequired,
      RegisterCaptchaUnavailableFailure() => l10n.captchaErrorUnavailable,
      RegisterServiceUnavailableFailure() =>
        l10n.registerErrorServiceUnavailable,
      _ => l10n.registerErrorServiceUnavailable,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final registerState = ref.watch(registerControllerProvider);
    final isBusy = registerState.isLoading || _preparingCaptcha;

    ref.listen<AsyncValue<void>>(registerControllerProvider, (previous, next) {
      final wasLoading = previous?.isLoading ?? false;
      if (wasLoading && !next.isLoading && !next.hasError) {
        TekoToast.show(
          context,
          l10n.registerCheckEmail,
          variant: TekoToastVariant.success,
        );
        context.go('/login');
      }
      if (wasLoading &&
          !next.isLoading &&
          next.error is RegisterCaptchaRequiredFailure &&
          !_captchaRetried) {
        _captchaRetried = true;
        unawaited(_send(rejected: true));
      }
    });

    return Scaffold(
      body: TekoGradientBackground(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l10n.registerTitle,
                  style: Theme.of(
                    context,
                  ).textTheme.headlineSmall?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 24),
                Container(
                  width: double.infinity,
                  constraints: const BoxConstraints(maxWidth: 400),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Semantics(
                          identifier: 'auth.register.first_name_field',
                          child: TextFormField(
                            controller: _firstNameController,
                            enabled: !isBusy,
                            decoration: InputDecoration(
                              labelText: l10n.registerFirstNameLabel,
                            ),
                            validator: (value) =>
                                (value == null || value.trim().isEmpty)
                                    ? l10n.registerFirstNameRequired
                                    : null,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Semantics(
                          identifier: 'auth.register.last_name_field',
                          child: TextFormField(
                            controller: _lastNameController,
                            enabled: !isBusy,
                            decoration: InputDecoration(
                              labelText: l10n.registerLastNameLabel,
                            ),
                            validator: (value) =>
                                (value == null || value.trim().isEmpty)
                                    ? l10n.registerLastNameRequired
                                    : null,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Semantics(
                          identifier: 'auth.register.email_field',
                          child: TextFormField(
                            controller: _emailController,
                            enabled: !isBusy,
                            keyboardType: TextInputType.emailAddress,
                            decoration: InputDecoration(
                              labelText: l10n.registerEmailLabel,
                            ),
                            validator: (value) =>
                                (value == null || value.trim().isEmpty)
                                    ? l10n.registerEmailRequired
                                    : null,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Semantics(
                          identifier: 'auth.register.phone_field',
                          child: TextFormField(
                            controller: _phoneNumberController,
                            enabled: !isBusy,
                            keyboardType: TextInputType.phone,
                            decoration: InputDecoration(
                              labelText: l10n.registerPhoneNumberLabel,
                            ),
                            validator: (value) =>
                                (value == null || value.trim().isEmpty)
                                    ? l10n.registerPhoneNumberRequired
                                    : null,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TekoPasswordField(
                          controller: _passwordController,
                          enabled: !isBusy,
                          labelText: l10n.registerPasswordLabel,
                          semanticsIdentifier: 'auth.register.password_field',
                          validator: (value) {
                            if (value == null || value.isEmpty) {
                              return l10n.registerPasswordRequired;
                            }
                            if (value.length < 8) {
                              return l10n.registerPasswordTooShort;
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        TekoPasswordField(
                          controller: _confirmPasswordController,
                          enabled: !isBusy,
                          labelText: l10n.registerConfirmPasswordLabel,
                          semanticsIdentifier:
                              'auth.register.confirm_password_field',
                          validator: (value) =>
                              value != _passwordController.text
                                  ? l10n.registerPasswordsDoNotMatch
                                  : null,
                        ),
                        const SizedBox(height: 12),
                        // Row simple (no CheckboxListTile): el Container que envuelve este Form
                        // pinta su propio fondo vía BoxDecoration, sin un Material ancestro — un
                        // ListTile ahí adentro no puede pintar su ripple/fondo (ver
                        // legal_consent_screen.dart, que sí usa CheckboxListTile porque está
                        // dentro de un Card, que ya es Material).
                        GestureDetector(
                          onTap: isBusy
                              ? null
                              : () => setState(
                                    () => _acceptTerms = !_acceptTerms,
                                  ),
                          behavior: HitTestBehavior.opaque,
                          child: Row(
                            children: [
                              Semantics(
                                identifier:
                                    'auth.register.accept_terms_checkbox',
                                child: Checkbox(
                                  value: _acceptTerms,
                                  onChanged: isBusy
                                      ? null
                                      : (checked) => setState(
                                            () =>
                                                _acceptTerms = checked ?? false,
                                          ),
                                ),
                              ),
                              Expanded(child: Text(l10n.registerAcceptTerms)),
                            ],
                          ),
                        ),
                        if (_acceptTermsTouched && !_acceptTerms)
                          Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                l10n.registerAcceptTermsRequired,
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        if (registerState.hasError) ...[
                          const SizedBox(height: 4),
                          Text(
                            _errorMessage(l10n, registerState.error),
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ],
                        const SizedBox(height: 24),
                        Semantics(
                          identifier: 'auth.register.submit_button',
                          child: FilledButton(
                            onPressed: isBusy ? null : _submit,
                            child: registerState.isLoading || _loadingCaptcha
                                ? const SizedBox(
                                    height: 16,
                                    width: 16,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(l10n.registerSubmit),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Semantics(
                          identifier: 'auth.register.login_link',
                          child: TextButton(
                            onPressed: () => context.go('/login'),
                            child: Text(l10n.registerSignIn),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
