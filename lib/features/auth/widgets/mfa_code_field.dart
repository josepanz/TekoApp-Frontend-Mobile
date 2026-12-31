import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';

/// Campo del segundo factor: código TOTP de 6 dígitos (teclado numérico y autocompletado de
/// código de un solo uso) o, con [recovery], un código de recuperación.
class MfaCodeField extends StatelessWidget {
  const MfaCodeField({
    super.key,
    required this.controller,
    required this.semanticsIdentifier,
    this.recovery = false,
    this.enabled = true,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String semanticsIdentifier;
  final bool recovery;
  final bool enabled;
  final VoidCallback? onSubmitted;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Semantics(
      identifier: semanticsIdentifier,
      child: TextFormField(
        // La clave fuerza a reconstruir el teclado al cambiar de modo.
        key: ValueKey(recovery ? 'mfa_recovery_field' : 'mfa_code_field'),
        controller: controller,
        enabled: enabled,
        autocorrect: false,
        enableSuggestions: false,
        keyboardType: recovery ? TextInputType.text : TextInputType.number,
        autofillHints: recovery ? null : const [AutofillHints.oneTimeCode],
        inputFormatters: recovery
            ? [LengthLimitingTextInputFormatter(32)]
            : [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
        decoration: InputDecoration(
          labelText: recovery ? l10n.mfaRecoveryCodeLabel : l10n.mfaCodeLabel,
          border: const OutlineInputBorder(),
        ),
        validator: (value) {
          final text = value?.trim() ?? '';
          if (recovery) {
            return text.isEmpty ? l10n.mfaRecoveryCodeRequired : null;
          }
          return text.length == 6 ? null : l10n.mfaCodeRequired;
        },
        onFieldSubmitted:
            onSubmitted == null ? null : (_) => onSubmitted!.call(),
      ),
    );
  }
}
