import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/session_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/async_state_view.dart';
import '../../../shared/widgets/teko_badge.dart';
import '../../../shared/widgets/teko_button.dart';
import '../../../shared/widgets/teko_card.dart';
import '../../../shared/widgets/teko_empty_state.dart';
import '../../../shared/widgets/teko_toast.dart';
import '../models/auth_session.dart';
import '../models/session_failure.dart';
import '../providers/revoke_other_sessions_controller_provider.dart';
import '../providers/revoke_session_controller_provider.dart';
import '../providers/sessions_provider.dart';
import 'session_labels.dart';

/// "Mi perfil" → "Sesiones activas": dispositivos con la sesión iniciada, para cualquier rol.
class SessionsScreen extends ConsumerStatefulWidget {
  const SessionsScreen({super.key});

  @override
  ConsumerState<SessionsScreen> createState() => _SessionsScreenState();
}

class _SessionsScreenState extends ConsumerState<SessionsScreen> {
  bool _isLoggingOut = false;

  Future<bool> _confirm({
    required String title,
    required String message,
    required String action,
  }) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(l10n.sessionsDialogCancel),
          ),
          TextButton(
            key: const Key('sessions_dialog_confirm_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: Text(action),
          ),
        ],
      ),
    );
    return confirmed ?? false;
  }

  Future<void> _close(AuthSession session) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await _confirm(
      title: l10n.sessionsCloseTitle,
      message: session.current
          ? l10n.sessionsCloseCurrentMessage
          : l10n.sessionsCloseMessage,
      action: l10n.sessionsCloseButton,
    );
    if (!confirmed || !mounted) return;

    // Cerrar la sesión propia es el logout de siempre: revoca en el backend y limpia lo local.
    if (session.current) {
      setState(() => _isLoggingOut = true);
      await ref.read(sessionProvider.notifier).logout();
      if (mounted) setState(() => _isLoggingOut = false);
      return;
    }

    await ref.read(revokeSessionControllerProvider.notifier).submit(session.id);
    if (!mounted) return;
    final error = ref.read(revokeSessionControllerProvider).error;
    _notify(error, success: l10n.sessionsClosedNotice);
  }

  Future<void> _closeOthers() async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await _confirm(
      title: l10n.sessionsCloseOthersTitle,
      message: l10n.sessionsCloseOthersMessage,
      action: l10n.sessionsCloseOthersButton,
    );
    if (!confirmed || !mounted) return;

    await ref.read(revokeOtherSessionsControllerProvider.notifier).submit();
    if (!mounted) return;
    final result = ref.read(revokeOtherSessionsControllerProvider);
    _notify(
      result.error,
      success: l10n.sessionsClosedOthersNotice(result.valueOrNull ?? 0),
    );
  }

  void _notify(Object? error, {required String success}) {
    final l10n = AppLocalizations.of(context)!;
    TekoToast.show(
      context,
      error == null ? success : _errorMessage(l10n, error),
      variant:
          error == null ? TekoToastVariant.success : TekoToastVariant.error,
    );
  }

  String _errorMessage(AppLocalizations l10n, Object? error) {
    return switch (error) {
      SessionNotFoundFailure() => l10n.sessionsErrorNotFound,
      CurrentSessionUnknownFailure() => l10n.sessionsErrorCurrentUnknown,
      SessionNoConnectionFailure() => l10n.sessionsErrorNoConnection,
      _ => l10n.sessionsErrorService,
    };
  }

  /// El indicador de "deslizar para actualizar" espera la lista nueva; si falla, la pantalla
  /// muestra el estado de error.
  Future<void> _refresh() async {
    try {
      ref.invalidate(sessionsProvider);
      await ref.read(sessionsProvider.future);
    } on Exception {
      // El error ya queda en `sessionsProvider`.
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final sessions = ref.watch(sessionsProvider);
    final isBusy = _isLoggingOut ||
        ref.watch(revokeSessionControllerProvider).isLoading ||
        ref.watch(revokeOtherSessionsControllerProvider).isLoading;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.sessionsTitle)),
      body: AsyncStateView<List<AuthSession>>(
        isLoading: sessions.isLoading && !sessions.hasValue,
        hasError: sessions.hasError && !sessions.isLoading,
        data: sessions.valueOrNull,
        errorMessage: _errorMessage(l10n, sessions.error),
        onRetry: () => ref.invalidate(sessionsProvider),
        builder: (context, items) => RefreshIndicator(
          onRefresh: _refresh,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              if (items.isEmpty)
                TekoEmptyState(
                  title: l10n.sessionsEmpty,
                  icon: Icons.devices_outlined,
                  compact: true,
                )
              else
                for (final session in items) ...[
                  _SessionCard(
                    key: Key('session_card_${session.id}'),
                    session: session,
                    onClose: isBusy ? null : () => _close(session),
                  ),
                  const SizedBox(height: 12),
                ],
              if (items.any((session) => !session.current))
                TekoButton(
                  key: const Key('sessions_close_others_button'),
                  semanticsIdentifier: 'auth.sessions.close_others_button',
                  label: l10n.sessionsCloseOthersButton,
                  variant: TekoButtonVariant.destructive,
                  onPressed: isBusy ? null : _closeOthers,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SessionCard extends StatelessWidget {
  const _SessionCard({
    super.key,
    required this.session,
    required this.onClose,
  });

  final AuthSession session;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final ip = session.ip;

    return TekoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            sessionDeviceLabel(l10n, session.userAgent),
            style: theme.textTheme.titleMedium,
          ),
          if (session.current) ...[
            const SizedBox(height: 8),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TekoBadge(
                label: l10n.sessionsCurrentBadge,
                variant: TekoBadgeVariant.success,
              ),
            ),
          ],
          const SizedBox(height: 8),
          if (ip != null) Text(l10n.sessionsIp(ip)),
          Text(
            sessionLastActivityLabel(
              l10n,
              session.lastUsedAt,
              now: DateTime.now(),
            ),
          ),
          const SizedBox(height: 12),
          TekoButton(
            key: Key('session_close_button_${session.id}'),
            semanticsIdentifier: 'auth.sessions.close_button',
            label: l10n.sessionsCloseButton,
            variant: TekoButtonVariant.outline,
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}
