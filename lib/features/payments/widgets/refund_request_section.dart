import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/teko_badge.dart';
import '../../../shared/widgets/teko_button.dart';
import '../../../shared/widgets/teko_card.dart';
import '../../../shared/widgets/teko_input.dart';
import '../../../shared/widgets/teko_toast.dart';
import '../models/payment_failure.dart';
import '../models/payment_status.dart';
import '../models/refund_request.dart';
import '../providers/refund_request_controller_provider.dart';
import '../providers/refund_requests_provider.dart';

/// Solicitudes de reembolso de un pago propio. El usuario no reembolsa: solicita, y el staff
/// aprueba o rechaza con motivo.
class RefundRequestSection extends ConsumerWidget {
  const RefundRequestSection({
    super.key,
    required this.paymentId,
    required this.paymentStatus,
    required this.refundableAmount,
  });

  /// `referenceId` (UUID) del pago.
  final String paymentId;
  final PaymentStatus paymentStatus;
  final double refundableAmount;

  bool get _isRefundable =>
      (paymentStatus == PaymentStatus.completed ||
          paymentStatus == PaymentStatus.partialRefunded) &&
      refundableAmount > 0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final requestsAsync = ref.watch(paymentRefundRequestsProvider(paymentId));
    final busy = ref.watch(refundRequestControllerProvider).isLoading;
    final requests = requestsAsync.valueOrNull ?? const <RefundRequest>[];
    final canRequest = _isRefundable &&
        requestsAsync.hasValue &&
        !requests.any((r) => r.status == RefundRequestStatus.pending);
    final hasError = requestsAsync.hasError && _isRefundable;

    if (requests.isEmpty && !canRequest && !hasError) {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.refundRequestSectionTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          if (hasError) ...[
            Text(l10n.refundRequestLoadError),
            TextButton(
              onPressed: () =>
                  ref.invalidate(paymentRefundRequestsProvider(paymentId)),
              child: Text(l10n.asyncStateRetryButton),
            ),
          ],
          for (final request in requests)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _RefundRequestCard(
                request: request,
                onCancel: busy ? null : () => _cancel(context, ref, request),
              ),
            ),
          if (canRequest)
            TekoButton(
              key: const Key('refund_request_button'),
              semanticsIdentifier: 'payments.refund_request.open_button',
              label: l10n.refundRequestButton,
              variant: TekoButtonVariant.outline,
              loading: busy,
              onPressed: busy ? null : () => _openForm(context, ref),
            ),
        ],
      ),
    );
  }

  Future<void> _openForm(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final result = await showDialog<(String, double?)>(
      context: context,
      builder: (context) =>
          _RefundRequestDialog(refundableAmount: refundableAmount),
    );
    if (result == null || !context.mounted) return;

    await ref.read(refundRequestControllerProvider.notifier).submit(
          paymentId,
          reason: result.$1,
          amount: result.$2,
        );
    if (!context.mounted) return;
    _toastResult(
      context,
      ref,
      success: l10n.refundRequestSent,
      conflict: l10n.refundRequestAlreadyPending,
    );
  }

  Future<void> _cancel(
    BuildContext context,
    WidgetRef ref,
    RefundRequest request,
  ) async {
    final l10n = AppLocalizations.of(context)!;
    await ref
        .read(refundRequestControllerProvider.notifier)
        .cancel(paymentId, request.referenceId);
    if (!context.mounted) return;
    _toastResult(
      context,
      ref,
      success: l10n.refundRequestCancelled,
      conflict: l10n.refundRequestNotPending,
    );
  }

  void _toastResult(
    BuildContext context,
    WidgetRef ref, {
    required String success,
    required String conflict,
  }) {
    final l10n = AppLocalizations.of(context)!;
    final error = ref.read(refundRequestControllerProvider).error;
    final message = switch (error) {
      null => success,
      PaymentConflictFailure(:final backendMessage) =>
        backendMessage ?? conflict,
      PaymentValidationFailure(:final backendMessage) =>
        backendMessage ?? l10n.refundRequestInvalid,
      _ => l10n.refundRequestError,
    };
    TekoToast.show(
      context,
      message,
      variant:
          error == null ? TekoToastVariant.success : TekoToastVariant.error,
    );
  }
}

class _RefundRequestCard extends StatelessWidget {
  const _RefundRequestCard({required this.request, required this.onCancel});

  final RefundRequest request;
  final VoidCallback? onCancel;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final (label, variant) = switch (request.status) {
      RefundRequestStatus.pending => (
          l10n.refundRequestStatusPending,
          TekoBadgeVariant.warning,
        ),
      RefundRequestStatus.approved => (
          l10n.refundRequestStatusApproved,
          TekoBadgeVariant.success,
        ),
      RefundRequestStatus.rejected => (
          l10n.refundRequestStatusRejected,
          TekoBadgeVariant.destructive,
        ),
      RefundRequestStatus.cancelled => (
          l10n.refundRequestStatusCancelled,
          TekoBadgeVariant.neutral,
        ),
    };
    final amount = request.amount;
    final decisionReason = request.decisionReason;

    return TekoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  amount == null
                      ? l10n.refundRequestFullAmount
                      : l10n.paymentAmountLabel(amount.round()),
                ),
              ),
              TekoBadge(label: label, variant: variant),
            ],
          ),
          const SizedBox(height: 8),
          Text(request.reason),
          if (decisionReason != null) ...[
            const SizedBox(height: 8),
            Text(l10n.refundRequestDecisionReason(decisionReason)),
          ],
          if (request.status == RefundRequestStatus.pending) ...[
            const SizedBox(height: 8),
            TekoButton(
              key: Key('refund_request_cancel_${request.referenceId}'),
              semanticsIdentifier: 'payments.refund_request.cancel_button',
              label: l10n.refundRequestCancelButton,
              variant: TekoButtonVariant.outline,
              size: TekoButtonSize.sm,
              onPressed: onCancel,
            ),
          ],
        ],
      ),
    );
  }
}

class _RefundRequestDialog extends StatefulWidget {
  const _RefundRequestDialog({required this.refundableAmount});

  final double refundableAmount;

  @override
  State<_RefundRequestDialog> createState() => _RefundRequestDialogState();
}

class _RefundRequestDialogState extends State<_RefundRequestDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reasonController = TextEditingController();
  final _amountController = TextEditingController();

  @override
  void dispose() {
    _reasonController.dispose();
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return AlertDialog(
      title: Text(l10n.refundRequestButton),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TekoInput(
                key: const Key('refund_request_reason_field'),
                semanticsIdentifier: 'payments.refund_request.reason_field',
                label: l10n.refundRequestReasonLabel,
                controller: _reasonController,
                maxLines: 4,
                validator: (value) {
                  final length = (value ?? '').trim().length;
                  if (length < 10) return l10n.refundRequestReasonShort;
                  if (length > 1000) return l10n.refundRequestReasonLong;
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TekoInput(
                key: const Key('refund_request_amount_field'),
                semanticsIdentifier: 'payments.refund_request.amount_field',
                label: l10n.refundRequestAmountLabel,
                controller: _amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                validator: (value) {
                  final text = (value ?? '').trim();
                  if (text.isEmpty) return null;
                  final parsed = double.tryParse(text);
                  if (parsed == null ||
                      parsed <= 0 ||
                      parsed > widget.refundableAmount) {
                    return l10n.refundRequestAmountInvalid(
                      widget.refundableAmount.round(),
                    );
                  }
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
          child: Text(l10n.refundRequestFormClose),
        ),
        TextButton(
          key: const Key('refund_request_submit_button'),
          onPressed: () {
            if (_formKey.currentState?.validate() != true) return;
            Navigator.of(context).pop(
              (
                _reasonController.text.trim(),
                double.tryParse(_amountController.text.trim()),
              ),
            );
          },
          child: Text(l10n.refundRequestSubmit),
        ),
      ],
    );
  }
}
