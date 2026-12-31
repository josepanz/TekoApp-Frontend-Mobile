import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/async_state_view.dart';
import '../../../shared/widgets/teko_button.dart';
import '../../../shared/widgets/teko_password_field.dart';
import '../../../shared/widgets/teko_toast.dart';
import '../models/mfa_failure.dart';
import '../models/mfa_status.dart';
import '../providers/authenticator_launcher_provider.dart';
import '../providers/confirm_mfa_controller_provider.dart';
import '../providers/disable_mfa_controller_provider.dart';
import '../providers/enroll_mfa_controller_provider.dart';
import '../providers/mfa_status_provider.dart';
import '../providers/regenerate_recovery_codes_controller_provider.dart';
import 'mfa_code_field.dart';

/// Qué formulario está abierto cuando la verificación ya está activa.
enum _EnabledAction { none, regenerate, disable }

/// "Mi perfil" → "Verificación en dos pasos": estado, alta con QR, baja y códigos de
/// recuperación. Los códigos se muestran una sola vez, así que no se puede salir de la pantalla
/// hasta confirmar que se guardaron.
class TwoStepVerificationScreen extends ConsumerStatefulWidget {
  const TwoStepVerificationScreen({super.key});

  @override
  ConsumerState<TwoStepVerificationScreen> createState() =>
      _TwoStepVerificationScreenState();
}

class _TwoStepVerificationScreenState
    extends ConsumerState<TwoStepVerificationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _passwordController = TextEditingController();
  final _codeController = TextEditingController();

  MfaEnrollment? _enrollment;
  List<String>? _codes;
  bool _codesSaved = false;
  _EnabledAction _action = _EnabledAction.none;
  bool _useRecovery = false;

  /// Error del último envío; se limpia al cambiar de formulario.
  Object? _error;

  @override
  void dispose() {
    _passwordController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  bool _validate() {
    final valid = _formKey.currentState?.validate() == true;
    if (valid) setState(() => _error = null);
    return valid;
  }

  void _resetForm({_EnabledAction action = _EnabledAction.none}) {
    _passwordController.clear();
    _codeController.clear();
    setState(() {
      _action = action;
      _useRecovery = false;
      _enrollment = null;
      _error = null;
    });
  }

  void _showCodes(List<String> codes) {
    _resetForm();
    setState(() {
      _codes = codes;
      _codesSaved = false;
    });
  }

  /// Errores que indican que la pantalla quedó desactualizada: se vuelve al estado real.
  void _onError(Object error) {
    if (error is MfaNotPendingFailure ||
        error is MfaAlreadyEnabledFailure ||
        error is MfaNotEnabledFailure) {
      _resetForm();
      ref.invalidate(mfaStatusProvider);
    }
    setState(() => _error = error);
  }

  void _listen<T>(
    ProviderListenable<AsyncValue<T>> provider,
    void Function(T value) onData,
  ) {
    ref.listen<AsyncValue<T>>(provider, (previous, next) {
      if (!(previous?.isLoading ?? false) || next.isLoading) return;
      if (next.hasError) {
        _onError(next.error!);
      } else {
        onData(next.value as T);
      }
    });
  }

  Future<void> _copy(String text) async {
    final l10n = AppLocalizations.of(context)!;
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    TekoToast.show(context, l10n.mfaCopied);
  }

  Future<void> _openAuthenticator(String otpauthUri) async {
    final opened =
        await ref.read(authenticatorLauncherProvider)(Uri.parse(otpauthUri));
    if (!mounted || opened) return;
    TekoToast.show(
      context,
      AppLocalizations.of(context)!.mfaOpenAuthenticatorError,
      variant: TekoToastVariant.error,
    );
  }

  String _errorMessage(AppLocalizations l10n, Object error) {
    return switch (error) {
      MfaInvalidCredentialsFailure() => _action == _EnabledAction.disable
          ? l10n.mfaErrorInvalidPasswordOrCode
          : l10n.mfaErrorInvalidPassword,
      MfaWrongCodeFailure() => l10n.mfaErrorInvalidCode,
      MfaAlreadyEnabledFailure() => l10n.mfaErrorAlreadyEnabled,
      MfaNotPendingFailure() => l10n.mfaErrorNotPending,
      MfaNotEnabledFailure() => l10n.mfaErrorNotEnabled,
      MfaTooManyAttemptsFailure(:final retryAfterMinutes) =>
        retryAfterMinutes == null
            ? l10n.mfaErrorTooManyAttemptsNoTime
            : l10n.mfaErrorTooManyAttempts(retryAfterMinutes),
      MfaUnavailableFailure() => l10n.mfaErrorUnavailable,
      MfaNoConnectionFailure() => l10n.mfaErrorNoConnection,
      _ => l10n.mfaErrorService,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    _listen<MfaEnrollment?>(enrollMfaControllerProvider, (enrollment) {
      _passwordController.clear();
      setState(() => _enrollment = enrollment);
    });
    _listen<List<String>?>(confirmMfaControllerProvider, (codes) {
      _showCodes(codes!);
    });
    _listen<List<String>?>(regenerateRecoveryCodesControllerProvider, (codes) {
      _showCodes(codes!);
    });
    _listen<void>(disableMfaControllerProvider, (_) {
      _resetForm();
      TekoToast.show(
        context,
        l10n.mfaDisabledNotice,
        variant: TekoToastVariant.success,
      );
    });

    final busy = ref.watch(enrollMfaControllerProvider).isLoading ||
        ref.watch(confirmMfaControllerProvider).isLoading ||
        ref.watch(regenerateRecoveryCodesControllerProvider).isLoading ||
        ref.watch(disableMfaControllerProvider).isLoading;
    final status = ref.watch(mfaStatusProvider);

    final Widget body;
    if (_codes != null) {
      body = _buildCodes(l10n, _codes!);
    } else if (_enrollment != null) {
      body = _buildEnrollment(l10n, _enrollment!, busy);
    } else {
      body = AsyncStateView<MfaStatus>(
        isLoading: status.isLoading && !status.hasValue,
        hasError: status.hasError,
        data: status.valueOrNull,
        errorMessage: l10n.mfaStatusError,
        onRetry: () => ref.invalidate(mfaStatusProvider),
        builder: (context, value) => value.enabled
            ? _buildEnabled(l10n, value, busy)
            : _buildDisabled(l10n, busy),
      );
    }

    // Con una operación en curso o códigos sin guardar, salir los perdería para siempre.
    return PopScope(
      canPop: _codes == null && !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(l10n.mfaTitle)),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Form(key: _formKey, child: body),
        ),
      ),
    );
  }

  Widget _buildError(AppLocalizations l10n) {
    final error = _error;
    if (error == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Semantics(
        identifier: 'auth.two_step.error_message',
        child: Text(
          _errorMessage(l10n, error),
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
      ),
    );
  }

  Widget _buildPasswordField(AppLocalizations l10n, bool busy) {
    return TekoPasswordField(
      controller: _passwordController,
      enabled: !busy,
      labelText: l10n.loginPasswordLabel,
      semanticsIdentifier: 'auth.two_step.password_field',
      validator: (value) =>
          (value == null || value.isEmpty) ? l10n.loginPasswordRequired : null,
    );
  }

  Widget _buildDisabled(AppLocalizations l10n, bool busy) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.mfaStatusDisabled,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(l10n.mfaIntro),
        const SizedBox(height: 16),
        _buildPasswordField(l10n, busy),
        _buildError(l10n),
        const SizedBox(height: 16),
        TekoButton(
          key: const Key('mfa_enable_button'),
          semanticsIdentifier: 'auth.two_step.enable_button',
          label: l10n.mfaEnableButton,
          loading: busy,
          onPressed: busy
              ? null
              : () {
                  if (!_validate()) return;
                  ref
                      .read(enrollMfaControllerProvider.notifier)
                      .submit(password: _passwordController.text);
                },
        ),
      ],
    );
  }

  Widget _buildEnrollment(
    AppLocalizations l10n,
    MfaEnrollment enrollment,
    bool busy,
  ) {
    void confirm() {
      if (busy || !_validate()) return;
      ref
          .read(confirmMfaControllerProvider.notifier)
          .submit(code: _codeController.text.trim());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(l10n.mfaScanHint),
        const SizedBox(height: 16),
        Center(
          // Fondo blanco fijo: un QR sobre fondo oscuro no lo leen todos los lectores.
          child: QrImageView(
            data: enrollment.otpauthUri,
            size: 220,
            backgroundColor: Colors.white,
            semanticsLabel: l10n.mfaQrLabel,
          ),
        ),
        const SizedBox(height: 16),
        Text(l10n.mfaSecretLabel),
        const SizedBox(height: 4),
        SelectableText(
          enrollment.secret,
          key: const Key('mfa_secret_text'),
          style: const TextStyle(fontFamily: 'monospace'),
        ),
        const SizedBox(height: 8),
        TekoButton(
          key: const Key('mfa_copy_secret_button'),
          semanticsIdentifier: 'auth.two_step.copy_secret_button',
          label: l10n.mfaCopySecret,
          variant: TekoButtonVariant.outline,
          icon: Icons.copy,
          onPressed: () => _copy(enrollment.secret),
        ),
        const SizedBox(height: 8),
        TekoButton(
          key: const Key('mfa_open_authenticator_button'),
          semanticsIdentifier: 'auth.two_step.open_authenticator_button',
          label: l10n.mfaOpenAuthenticator,
          variant: TekoButtonVariant.outline,
          icon: Icons.open_in_new,
          onPressed: () => _openAuthenticator(enrollment.otpauthUri),
        ),
        const SizedBox(height: 24),
        MfaCodeField(
          controller: _codeController,
          semanticsIdentifier: 'auth.two_step.code_field',
          enabled: !busy,
          onSubmitted: confirm,
        ),
        _buildError(l10n),
        const SizedBox(height: 16),
        TekoButton(
          key: const Key('mfa_confirm_button'),
          semanticsIdentifier: 'auth.two_step.confirm_button',
          label: l10n.mfaConfirmButton,
          loading: busy,
          onPressed: busy ? null : confirm,
        ),
        const SizedBox(height: 8),
        TekoButton(
          key: const Key('mfa_cancel_button'),
          label: l10n.mfaCancel,
          variant: TekoButtonVariant.ghost,
          onPressed: busy ? null : _resetForm,
        ),
      ],
    );
  }

  Widget _buildCodes(AppLocalizations l10n, List<String> codes) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.mfaRecoveryCodesTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        Text(l10n.mfaRecoveryCodesHint),
        const SizedBox(height: 16),
        SelectableText(
          codes.join('\n'),
          key: const Key('mfa_recovery_codes_text'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontFamily: 'monospace', height: 1.8),
        ),
        const SizedBox(height: 16),
        TekoButton(
          key: const Key('mfa_copy_codes_button'),
          semanticsIdentifier: 'auth.two_step.copy_codes_button',
          label: l10n.mfaCopyCodes,
          variant: TekoButtonVariant.outline,
          icon: Icons.copy,
          onPressed: () => _copy(codes.join('\n')),
        ),
        const SizedBox(height: 8),
        CheckboxListTile(
          key: const Key('mfa_codes_saved_checkbox'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(l10n.mfaCodesSaved),
          value: _codesSaved,
          onChanged: (value) => setState(() => _codesSaved = value ?? false),
        ),
        const SizedBox(height: 8),
        TekoButton(
          key: const Key('mfa_codes_done_button'),
          semanticsIdentifier: 'auth.two_step.codes_done_button',
          label: l10n.mfaDone,
          onPressed: _codesSaved ? () => setState(() => _codes = null) : null,
        ),
      ],
    );
  }

  Widget _buildEnabled(AppLocalizations l10n, MfaStatus status, bool busy) {
    final enabledAt = status.enabledAt;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.mfaStatusEnabled,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        if (enabledAt != null)
          Text(
            l10n.mfaEnabledSince(
              MaterialLocalizations.of(context)
                  .formatMediumDate(enabledAt.toLocal()),
            ),
          ),
        Text(l10n.mfaRecoveryCodesRemaining(status.recoveryCodesRemaining)),
        const SizedBox(height: 16),
        ...switch (_action) {
          _EnabledAction.none => [
              _buildError(l10n),
              const SizedBox(height: 8),
              TekoButton(
                key: const Key('mfa_regenerate_button'),
                semanticsIdentifier: 'auth.two_step.regenerate_button',
                label: l10n.mfaRegenerateButton,
                variant: TekoButtonVariant.outline,
                onPressed: () => _resetForm(action: _EnabledAction.regenerate),
              ),
              const SizedBox(height: 8),
              TekoButton(
                key: const Key('mfa_disable_button'),
                semanticsIdentifier: 'auth.two_step.disable_button',
                label: l10n.mfaDisableButton,
                variant: TekoButtonVariant.destructive,
                onPressed: () => _resetForm(action: _EnabledAction.disable),
              ),
            ],
          _EnabledAction.regenerate => _buildRegenerate(l10n, busy),
          _EnabledAction.disable => _buildDisable(l10n, busy),
        },
      ],
    );
  }

  List<Widget> _buildRegenerate(AppLocalizations l10n, bool busy) {
    void submit() {
      if (busy || !_validate()) return;
      ref
          .read(regenerateRecoveryCodesControllerProvider.notifier)
          .submit(code: _codeController.text.trim());
    }

    return [
      Text(l10n.mfaRegenerateHint),
      const SizedBox(height: 12),
      MfaCodeField(
        controller: _codeController,
        semanticsIdentifier: 'auth.two_step.code_field',
        enabled: !busy,
        onSubmitted: submit,
      ),
      _buildError(l10n),
      const SizedBox(height: 16),
      TekoButton(
        key: const Key('mfa_regenerate_confirm_button'),
        semanticsIdentifier: 'auth.two_step.regenerate_confirm_button',
        label: l10n.mfaRegenerateButton,
        loading: busy,
        onPressed: busy ? null : submit,
      ),
      const SizedBox(height: 8),
      TekoButton(
        key: const Key('mfa_cancel_button'),
        label: l10n.mfaCancel,
        variant: TekoButtonVariant.ghost,
        onPressed: busy ? null : _resetForm,
      ),
    ];
  }

  List<Widget> _buildDisable(AppLocalizations l10n, bool busy) {
    void submit() {
      if (busy || !_validate()) return;
      final value = _codeController.text.trim();
      ref.read(disableMfaControllerProvider.notifier).submit(
            password: _passwordController.text,
            code: _useRecovery ? null : value,
            recoveryCode: _useRecovery ? value : null,
          );
    }

    return [
      Text(l10n.mfaDisableHint),
      const SizedBox(height: 12),
      _buildPasswordField(l10n, busy),
      const SizedBox(height: 12),
      MfaCodeField(
        controller: _codeController,
        semanticsIdentifier: 'auth.two_step.code_field',
        recovery: _useRecovery,
        enabled: !busy,
        onSubmitted: submit,
      ),
      TekoButton(
        key: const Key('mfa_disable_toggle_button'),
        label: _useRecovery ? l10n.mfaUseCode : l10n.mfaUseRecoveryCode,
        variant: TekoButtonVariant.ghost,
        onPressed: busy
            ? null
            : () {
                _codeController.clear();
                setState(() => _useRecovery = !_useRecovery);
              },
      ),
      _buildError(l10n),
      const SizedBox(height: 16),
      TekoButton(
        key: const Key('mfa_disable_confirm_button'),
        semanticsIdentifier: 'auth.two_step.disable_confirm_button',
        label: l10n.mfaDisableButton,
        variant: TekoButtonVariant.destructive,
        loading: busy,
        onPressed: busy ? null : submit,
      ),
      const SizedBox(height: 8),
      TekoButton(
        key: const Key('mfa_cancel_button'),
        label: l10n.mfaCancel,
        variant: TekoButtonVariant.ghost,
        onPressed: busy ? null : _resetForm,
      ),
    ];
  }
}
