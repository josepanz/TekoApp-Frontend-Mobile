import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/teko_button.dart';
import '../../payment_disputes/widgets/payment_disputes_section.dart';
import '../models/payment.dart';
import '../models/payment_status.dart';
import '../providers/payment_detail_provider.dart';
import '../providers/tip_config_provider.dart';
import 'payment_status_badge.dart';
import 'refund_request_section.dart';
import 'tip_dialog.dart';

/// Detalle de un pago por su `id` (UUID) + solicitud de reembolso — ver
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

  /// DEF-BE-055: tras FAILED/CANCELLED el backend permite crear un pago nuevo para el servicio.
  bool get _isRetryable =>
      payment.status == PaymentStatus.failed ||
      payment.status == PaymentStatus.cancelled;

  bool get _isTippable =>
      (payment.status == PaymentStatus.completed ||
          payment.status == PaymentStatus.paid) &&
      payment.tip == null;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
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
          RefundRequestSection(
            paymentId: payment.referenceId,
            paymentStatus: payment.status,
            refundableAmount: payment.amountAvailableForRefund,
          ),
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
