import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/teko_toast.dart';
import '../../../shared/widgets/teko_button.dart';
import '../../../shared/widgets/teko_input.dart';
import '../../payment_disputes/widgets/payment_disputes_section.dart';
import '../models/payment.dart';
import '../models/payment_failure.dart';
import '../models/payment_status.dart';
import '../providers/payment_detail_provider.dart';
import '../providers/refund_payment_controller_provider.dart';
import '../providers/tip_config_provider.dart';
import 'payment_status_badge.dart';
import 'tip_dialog.dart';

/// Detalle de un pago por su `id` (UUID) + reembolso (parcial o total) — ver
/// `openspec/changes/0004-payments-and-ratings.md`.
class PaymentDetailScreen extends ConsumerWidget {
  const PaymentDetailScreen({super.key, required this.paymentId});

  final String paymentId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final paymentAsync = ref.watch(paymentDetailProvider(paymentId));

    return Scaffold(
      appBar: AppBar(title: Text(l10n.paymentDetailTitle)),
      body: switch (paymentAsync) {
        AsyncData(:final value) => _PaymentDetailBody(payment: value),
        AsyncError() => Center(child: Text(l10n.paymentDetailError)),
        _ => const Center(child: CircularProgressIndicator()),
      },
    );
  }
}

class _PaymentDetailBody extends ConsumerWidget {
  const _PaymentDetailBody({required this.payment});

  final Payment payment;

  bool get _isRefundable =>
      (payment.status == PaymentStatus.completed ||
          payment.status == PaymentStatus.partialRefunded) &&
      payment.amountAvailableForRefund > 0;

  /// DEF-BE-055: tras FAILED/CANCELLED el backend permite crear un pago nuevo para el servicio.
  bool get _isRetryable =>
      payment.status == PaymentStatus.failed ||
      payment.status == PaymentStatus.cancelled;

  bool get _isTippable =>
      (payment.status == PaymentStatus.completed ||
          payment.status == PaymentStatus.paid) &&
      payment.tip == null;

  Future<void> _openRefundDialog(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context)!;
    final formKey = GlobalKey<FormState>();
    final amountController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.paymentRefundDialogTitle),
        content: Form(
          key: formKey,
          child: TekoInput(
            key: const Key('refund_amount_field'),
            label: l10n.paymentRefundAmountLabel,
            controller: amountController,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
            ),
            validator: (value) {
              final parsed = double.tryParse((value ?? '').trim());
              if (parsed == null ||
                  parsed <= 0 ||
                  parsed > payment.amountAvailableForRefund) {
                return l10n.paymentRefundAmountRequired;
              }
              return null;
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.paymentRefundCancel),
          ),
          TextButton(
            key: const Key('refund_dialog_submit_button'),
            onPressed: () {
              if (formKey.currentState?.validate() != true) return;
              Navigator.of(context).pop(true);
            },
            child: Text(l10n.paymentRefundSubmit),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;

    final amount = double.parse(amountController.text.trim());
    await ref.read(refundPaymentControllerProvider.notifier).submit(
          payment.referenceId,
          amount: amount,
          reason: 'customer_request',
        );
    if (!context.mounted) return;

    final state = ref.read(refundPaymentControllerProvider);
    final message = switch (state.error) {
      null => l10n.paymentRefundSuccess,
      PaymentValidationFailure(:final backendMessage) =>
        backendMessage ?? l10n.paymentRefundError,
      PaymentConflictFailure(:final backendMessage) =>
        backendMessage ?? l10n.paymentRefundError,
      _ => l10n.paymentRefundError,
    };
    TekoToast.show(
      context,
      message,
      variant: state.error == null
          ? TekoToastVariant.success
          : TekoToastVariant.error,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final refundState = ref.watch(refundPaymentControllerProvider);
    // DEF-MOB-007: la config de propinas decide si se ofrece (isEnabled) y si es obligatoria
    // (isMandatory). Mientras carga o si falla se mantiene el botón: el diálogo reintenta la config
    // y avisa el error; el backend igual rechaza con `tips.TIPS_DISABLED`.
    final tipConfig =
        _isTippable ? ref.watch(tipConfigProvider).valueOrNull : null;
    final tipsDisabled = tipConfig != null && !tipConfig.isEnabled;
    final tipMandatory =
        tipConfig != null && tipConfig.isEnabled && tipConfig.isMandatory;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.paymentAmountLabel(payment.totalAmount.round()),
                  style: textTheme.titleLarge,
                ),
              ),
              PaymentStatusBadge(status: payment.status),
            ],
          ),
          if (payment.refundedAmount > 0) ...[
            const SizedBox(height: 8),
            Text(
              l10n.paymentAvailableForRefundLabel(
                payment.amountAvailableForRefund.round(),
              ),
            ),
          ],
          if (payment.tip != null) ...[
            const SizedBox(height: 8),
            Text(l10n.paymentTipLabel(payment.tip!.amount.round())),
          ],
          if (_isRefundable) ...[
            const SizedBox(height: 24),
            TekoButton(
              key: const Key('payment_refund_button'),
              label: l10n.paymentRefundButton,
              loading: refundState.isLoading,
              onPressed: refundState.isLoading
                  ? null
                  : () => _openRefundDialog(context, ref),
            ),
          ],
          if (_isRetryable) ...[
            const SizedBox(height: 24),
            TekoButton(
              key: const Key('payment_retry_button'),
              semanticsIdentifier: 'payments.detail.retry_button',
              label: l10n.paymentRetryButton,
              onPressed: () =>
                  context.push('/pagos/pagar/${payment.serviceId}'),
            ),
          ],
          if (_isTippable && !tipsDisabled) ...[
            const SizedBox(height: 12),
            if (tipMandatory) ...[
              Text(
                key: const Key('payment_tip_mandatory_note'),
                l10n.paymentTipMandatoryNote,
                style: textTheme.bodyMedium,
              ),
              const SizedBox(height: 8),
            ],
            TekoButton(
              key: const Key('payment_tip_button'),
              semanticsIdentifier: 'payments.detail.tip_button',
              label: l10n.paymentTipButton,
              variant: tipMandatory
                  ? TekoButtonVariant.primary
                  : TekoButtonVariant.outline,
              onPressed: () => showTipDialog(context, ref, payment),
            ),
          ],
          const SizedBox(height: 32),
          PaymentDisputesSection(
            paymentId: payment.referenceId,
            paymentStatus: payment.status,
          ),
        ],
      ),
    );
  }
}
