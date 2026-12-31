import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/teko_button.dart';
import '../models/login_failure.dart';
import '../providers/mfa_login_controller_provider.dart';
import 'login_error_message.dart';
import 'mfa_code_field.dart';

/// Cómo terminó el paso del segundo factor; salir con "atrás" devuelve `null`.
enum MfaLoginOutcome { success, expired }

/// Segundo paso del login: código de la app autenticadora o de recuperación. Devuelve el
/// resultado al formulario de login, que sigue con lo que corresponda (opt-in biométrico, home).
class MfaLoginScreen extends ConsumerStatefulWidget {
  const MfaLoginScreen({super.key, required this.mfaToken});

  final String mfaToken;

  @override
  ConsumerState<MfaLoginScreen> createState() => _MfaLoginScreenState();
}

class _MfaLoginScreenState extends ConsumerState<MfaLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  bool _useRecovery = false;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  void _submit() {
    if (ref.read(mfaLoginControllerProvider).isLoading) return;
    if (_formKey.currentState?.validate() != true) return;
    final value = _codeController.text.trim();
    ref.read(mfaLoginControllerProvider.notifier).submit(
          mfaToken: widget.mfaToken,
          code: _useRecovery ? null : value,
          recoveryCode: _useRecovery ? value : null,
        );
  }

  void _toggleMode() {
    _codeController.clear();
    _formKey.currentState?.reset();
    setState(() => _useRecovery = !_useRecovery);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = ref.watch(mfaLoginControllerProvider);

    ref.listen<AsyncValue<void>>(mfaLoginControllerProvider, (previous, next) {
      if (!(previous?.isLoading ?? false) || next.isLoading) return;
      if (!next.hasError) {
        context.pop(MfaLoginOutcome.success);
      } else if (next.error is MfaChallengeExpiredFailure) {
        context.pop(MfaLoginOutcome.expired);
      }
    });

    return PopScope(
      // Salir con el pedido en curso dejaría la sesión a medio abrir.
      canPop: !state.isLoading,
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.mfaTitle)),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _useRecovery
                      ? l10n.mfaLoginRecoveryHint
                      : l10n.mfaLoginCodeHint,
                ),
                const SizedBox(height: 16),
                MfaCodeField(
                  controller: _codeController,
                  semanticsIdentifier: 'auth.mfa.code_field',
                  recovery: _useRecovery,
                  enabled: !state.isLoading,
                  onSubmitted: _submit,
                ),
                if (state.hasError) ...[
                  const SizedBox(height: 12),
                  Semantics(
                    identifier: 'auth.mfa.error_message',
                    child: Text(
                      loginErrorMessage(l10n, state.error),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                TekoButton(
                  key: const Key('mfa_login_submit_button'),
                  semanticsIdentifier: 'auth.mfa.submit_button',
                  label: l10n.mfaLoginSubmit,
                  loading: state.isLoading,
                  onPressed: state.isLoading ? null : _submit,
                ),
                const SizedBox(height: 12),
                TekoButton(
                  key: const Key('mfa_login_toggle_button'),
                  semanticsIdentifier: 'auth.mfa.toggle_button',
                  label:
                      _useRecovery ? l10n.mfaUseCode : l10n.mfaUseRecoveryCode,
                  variant: TekoButtonVariant.ghost,
                  onPressed: state.isLoading ? null : _toggleMode,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
