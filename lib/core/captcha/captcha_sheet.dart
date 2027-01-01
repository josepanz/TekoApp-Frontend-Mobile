import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../l10n/app_localizations.dart';
import 'captcha_config.dart';
import 'captcha_config_repository.dart';
import 'captcha_view.dart';

/// Lee la configuración y, si corresponde, abre el desafío en una hoja inferior. [rejected] indica
/// que el backend rechazó el envío anterior y muestra por qué se vuelve a pedir. [onLoading] avisa
/// mientras se lee la configuración (puede tardar si el servidor está arrancando).
Future<CaptchaOutcome> requestCaptcha(
  BuildContext context,
  WidgetRef ref,
  CaptchaAction action, {
  bool rejected = false,
  ValueChanged<bool>? onLoading,
}) async {
  onLoading?.call(true);
  final config = await ref.read(captchaConfigRepositoryProvider).fetch();
  if (context.mounted) onLoading?.call(false);
  final name = config.challengeFor(action);
  if (name == null) return const CaptchaPassed(null);
  if (!context.mounted) return const CaptchaCancelled();

  final request = CaptchaViewRequest(
    issuer: config.issuer!,
    siteKey: config.siteKey!,
    action: name,
    language: Localizations.localeOf(context).languageCode,
    brightness: Theme.of(context).brightness,
  );
  final outcome = await showModalBottomSheet<CaptchaOutcome>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    // El arrastre competiría con los desafíos que se deslizan.
    enableDrag: false,
    builder: (_) => _CaptchaSheet(
      request: request,
      rejected: rejected,
      observeOnly: config.modeFor(action) == CaptchaMode.shadow,
    ),
  );
  return outcome ?? const CaptchaCancelled();
}

class _CaptchaSheet extends ConsumerStatefulWidget {
  const _CaptchaSheet({
    required this.request,
    required this.rejected,
    required this.observeOnly,
  });

  final CaptchaViewRequest request;
  final bool rejected;

  /// Modo `shadow`: un desafío que no carga no puede frenar al usuario.
  final bool observeOnly;

  @override
  ConsumerState<_CaptchaSheet> createState() => _CaptchaSheetState();
}

class _CaptchaSheetState extends ConsumerState<_CaptchaSheet> {
  int _attempt = 0;
  bool _unavailable = false;
  bool _closed = false;

  void _close(CaptchaOutcome outcome) {
    // La vista puede avisar dos veces, o cuando la hoja ya se está cerrando.
    if (_closed || !mounted || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    _closed = true;
    Navigator.of(context).pop(outcome);
  }

  void _onUnavailable() {
    if (widget.observeOnly) {
      _close(const CaptchaPassed(null));
    } else if (mounted) {
      setState(() => _unavailable = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final errorStyle = TextStyle(color: theme.colorScheme.error);

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        20,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(l10n.captchaTitle, style: theme.textTheme.titleMedium),
            const SizedBox(height: 12),
            if (widget.rejected) ...[
              Text(
                l10n.captchaErrorRequired,
                style: errorStyle,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
            ],
            if (_unavailable)
              Text(
                l10n.captchaErrorUnavailable,
                style: errorStyle,
                textAlign: TextAlign.center,
              )
            else
              SizedBox(
                height: 240,
                child: KeyedSubtree(
                  key: ValueKey(_attempt),
                  child: ref.watch(captchaViewBuilderProvider)(
                    widget.request,
                    onToken: (token) => _close(CaptchaPassed(token)),
                    onUnavailable: _onUnavailable,
                  ),
                ),
              ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  key: const Key('captcha_cancel_button'),
                  onPressed: () => _close(const CaptchaCancelled()),
                  child: Text(l10n.captchaCancel),
                ),
                if (_unavailable)
                  FilledButton(
                    key: const Key('captcha_retry_button'),
                    onPressed: () => setState(() {
                      _unavailable = false;
                      _attempt++;
                    }),
                    child: Text(l10n.captchaRetry),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
