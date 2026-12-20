import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dispute_enums.dart';
import 'payment_disputes_provider.dart';
import 'payment_disputes_repository_provider.dart';

/// Abrir y retirar una disputa — invalida el historial del pago para que se vea al toque, mismo
/// criterio que `RefundPaymentController`. Un único controller con `_run` (ambas acciones son
/// mutuamente excluyentes en la pantalla).
class DisputeActionsController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> open(
    String paymentId, {
    required DisputeReason reason,
    required String description,
  }) =>
      _run(
        paymentId,
        () => ref
            .read(paymentDisputesRepositoryProvider)
            .open(paymentId, reason: reason, description: description),
      );

  Future<void> withdraw(String paymentId, String disputeId) => _run(
        paymentId,
        () => ref
            .read(paymentDisputesRepositoryProvider)
            .withdraw(paymentId, disputeId),
      );

  Future<void> _run(String paymentId, Future<Object?> Function() action) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      try {
        await action();
      } finally {
        // También ante un 409 (otra disputa ganó / el staff ya la tomó) el historial quedó viejo.
        ref.invalidate(paymentDisputesProvider(paymentId));
      }
    });
  }
}

final disputeActionsControllerProvider =
    AsyncNotifierProvider<DisputeActionsController, void>(
  DisputeActionsController.new,
);
