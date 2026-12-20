import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/auth/session_provider.dart';
import '../../../core/auth/session_state.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/async_state_view.dart';
import '../../../shared/widgets/teko_badge.dart';
import '../../../shared/widgets/teko_button.dart';
import '../../../shared/widgets/teko_card.dart';
import '../../../shared/widgets/teko_input.dart';
import '../../../shared/widgets/teko_toast.dart';
import '../../payments/models/payment_status.dart';
import '../models/dispute.dart';
import '../models/dispute_enums.dart';
import '../models/dispute_failure.dart';
import '../providers/dispute_actions_controller_provider.dart';
import '../providers/payment_disputes_provider.dart';
import 'dispute_labels.dart';

/// Disputas de un pago — paridad con `PaymentDisputesSection` del portal web: historial, abrir
/// (cliente o profesional del pago, solo si está COMPLETED/PARTIAL_REFUNDED y no hay otra activa)
/// y retirar mientras siga OPEN (solo quien la abrió). La adjudicación es del staff, no de la app.
class PaymentDisputesSection extends ConsumerWidget {
  const PaymentDisputesSection({
    super.key,
    required this.paymentId,
    required this.paymentStatus,
  });

  /// `referenceId` (UUID) del pago.
  final String paymentId;
  final PaymentStatus paymentStatus;

  bool get _isDisputable =>
      paymentStatus == PaymentStatus.completed ||
      paymentStatus == PaymentStatus.partialRefunded;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final disputesAsync = ref.watch(paymentDisputesProvider(paymentId));
    final actions = ref.watch(disputeActionsControllerProvider);
    final session = ref.watch(sessionProvider);
    final myReferenceId =
        session is SessionAuthenticated ? session.user.referenceId : null;

    final disputes = disputesAsync.valueOrNull ?? const <Dispute>[];
    final hasActive = disputes.any((d) => d.status.isActive);
    final canOpen = _isDisputable && !hasActive && disputesAsync.hasValue;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          l10n.disputesTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        AsyncStateView<List<Dispute>>(
          isLoading: disputesAsync.isLoading,
          hasError: disputesAsync.hasError,
          data: disputesAsync.valueOrNull,
          isEmpty: disputes.isEmpty,
          emptyMessage: l10n.disputesEmptyTitle,
          emptyDescription: _isDisputable
              ? l10n.disputesEmptyDescription
              : l10n.disputesEmptyNotDisputable,
          emptyIcon: Icons.gpp_maybe_outlined,
          emptyCompact: true,
          errorMessage: l10n.disputesLoadError,
          onRetry: () => ref.invalidate(paymentDisputesProvider(paymentId)),
          builder: (context, items) => Column(
            children: [
              for (final dispute in items)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: _DisputeCard(
                    dispute: dispute,
                    canWithdraw: dispute.status == DisputeStatus.open &&
                        dispute.openedBy.referenceId == myReferenceId,
                    busy: actions.isLoading,
                    onWithdraw: () => _confirmWithdraw(context, ref, dispute),
                  ),
                ),
            ],
          ),
        ),
        if (canOpen) ...[
          const SizedBox(height: 8),
          TekoButton(
            key: const Key('dispute_open_button'),
            semanticsIdentifier: 'payments.dispute.open_button',
            label: l10n.disputeOpenButton,
            variant: TekoButtonVariant.outline,
            loading: actions.isLoading,
            onPressed: actions.isLoading ? null : () => _openForm(context, ref),
          ),
        ],
      ],
    );
  }

  Future<void> _openForm(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final result = await showDialog<(DisputeReason, String)>(
      context: context,
      builder: (context) => const _OpenDisputeDialog(),
    );
    if (result == null || !context.mounted) return;

    await ref.read(disputeActionsControllerProvider.notifier).open(
          paymentId,
          reason: result.$1,
          description: result.$2,
        );
    if (!context.mounted) return;
    _toastResult(context, ref, l10n, success: l10n.disputeOpenedToast);
  }

  Future<void> _confirmWithdraw(
    BuildContext context,
    WidgetRef ref,
    Dispute dispute,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.disputeWithdrawConfirmTitle),
        content: Text(l10n.disputeWithdrawConfirmDescription),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.disputeWithdrawConfirmCancel),
          ),
          Semantics(
            identifier: 'payments.dispute.withdraw_confirm_button',
            child: TextButton(
              key: const Key('dispute_withdraw_confirm_button'),
              onPressed: () => Navigator.of(context).pop(true),
              child: Text(l10n.disputeWithdrawConfirmAccept),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    await ref
        .read(disputeActionsControllerProvider.notifier)
        .withdraw(paymentId, dispute.referenceId);
    if (!context.mounted) return;
    _toastResult(context, ref, l10n, success: l10n.disputeWithdrawnToast);
  }

  void _toastResult(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n, {
    required String success,
  }) {
    final error = ref.read(disputeActionsControllerProvider).error;
    final message = switch (error) {
      null => success,
      DisputeValidationFailure(:final backendMessage) =>
        backendMessage ?? l10n.disputeActionError,
      DisputeConflictFailure(:final backendMessage) =>
        backendMessage ?? l10n.disputeActionError,
      _ => l10n.disputeActionError,
    };
    TekoToast.show(
      context,
      message,
      variant:
          error == null ? TekoToastVariant.success : TekoToastVariant.error,
    );
  }
}

class _DisputeCard extends StatelessWidget {
  const _DisputeCard({
    required this.dispute,
    required this.canWithdraw,
    required this.busy,
    required this.onWithdraw,
  });

  final Dispute dispute;
  final bool canWithdraw;
  final bool busy;
  final VoidCallback onWithdraw;

  TekoBadgeVariant get _badgeVariant => switch (dispute.status) {
        DisputeStatus.open => TekoBadgeVariant.warning,
        DisputeStatus.underReview => TekoBadgeVariant.info,
        DisputeStatus.resolved => TekoBadgeVariant.success,
        DisputeStatus.rejected => TekoBadgeVariant.destructive,
        DisputeStatus.withdrawn => TekoBadgeVariant.neutral,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final adjudicator = dispute.adjudicatedBy;
    final resolution = dispute.resolution;
    final refund = dispute.refundAmount;
    final notes = dispute.resolutionNotes;

    return TekoCard(
      key: Key('dispute_card_${dispute.referenceId}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  disputeReasonLabel(l10n, dispute.reason),
                  style: textTheme.titleSmall,
                ),
              ),
              Semantics(
                identifier: 'payments.dispute.status_badge',
                child: TekoBadge(
                  label: disputeStatusLabel(l10n, dispute.status),
                  variant: _badgeVariant,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            l10n.disputeOpenedAt(
              DateFormat.yMd(l10n.localeName).add_Hm().format(
                    dispute.createdAt.toLocal(),
                  ),
            ),
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Text(dispute.description),
          if (adjudicator != null &&
              dispute.status == DisputeStatus.underReview) ...[
            const SizedBox(height: 8),
            Text(l10n.disputeUnderReviewBy(adjudicator.fullName)),
          ],
          if (resolution != null) ...[
            const SizedBox(height: 8),
            Text(
              '${l10n.disputeResolutionTitle}: '
              '${disputeResolutionLabel(l10n, resolution)}',
              style: textTheme.titleSmall,
            ),
            if (refund != null && refund > 0)
              Text(l10n.disputeRefundAmount(refund.round())),
            if (notes != null && notes.isNotEmpty) Text(notes),
          ],
          if (canWithdraw) ...[
            const SizedBox(height: 8),
            TekoButton(
              key: Key('dispute_withdraw_button_${dispute.referenceId}'),
              semanticsIdentifier: 'payments.dispute.withdraw_button',
              label: l10n.disputeWithdrawButton,
              variant: TekoButtonVariant.outline,
              size: TekoButtonSize.sm,
              onPressed: busy ? null : onWithdraw,
            ),
          ],
        ],
      ),
    );
  }
}

class _OpenDisputeDialog extends StatefulWidget {
  const _OpenDisputeDialog();

  @override
  State<_OpenDisputeDialog> createState() => _OpenDisputeDialogState();
}

class _OpenDisputeDialogState extends State<_OpenDisputeDialog> {
  final _formKey = GlobalKey<FormState>();
  final _descriptionController = TextEditingController();
  DisputeReason _reason = DisputeReason.poorServiceQuality;

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AlertDialog(
      title: Text(l10n.disputeFormTitle),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.disputeFormDescription),
              const SizedBox(height: 12),
              Semantics(
                identifier: 'payments.dispute.reason_field',
                child: DropdownButtonFormField<DisputeReason>(
                  key: const Key('dispute_reason_field'),
                  initialValue: _reason,
                  isExpanded: true,
                  decoration:
                      InputDecoration(labelText: l10n.disputeFormReason),
                  items: [
                    for (final reason in DisputeReason.values)
                      DropdownMenuItem(
                        value: reason,
                        child: Text(disputeReasonLabel(l10n, reason)),
                      ),
                  ],
                  onChanged: (value) {
                    if (value != null) setState(() => _reason = value);
                  },
                ),
              ),
              const SizedBox(height: 12),
              TekoInput(
                key: const Key('dispute_description_field'),
                semanticsIdentifier: 'payments.dispute.description_field',
                label: l10n.disputeFormDescriptionLabel,
                controller: _descriptionController,
                maxLines: 4,
                validator: (value) {
                  final length = (value ?? '').trim().length;
                  if (length < 10) return l10n.disputeErrorDescriptionShort;
                  if (length > 2000) return l10n.disputeErrorDescriptionLong;
                  return null;
                },
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.disputeFormCancel),
        ),
        Semantics(
          identifier: 'payments.dispute.submit_button',
          child: TextButton(
            key: const Key('dispute_submit_button'),
            onPressed: () {
              if (_formKey.currentState?.validate() != true) return;
              Navigator.of(context)
                  .pop((_reason, _descriptionController.text.trim()));
            },
            child: Text(l10n.disputeFormSubmit),
          ),
        ),
      ],
    );
  }
}
