import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'refund_requests_provider.dart';

/// Solicitar y cancelar un reembolso — mismo criterio que `DisputeActionsController`.
class RefundRequestController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> submit(
    String paymentId, {
    required String reason,
    double? amount,
  }) =>
      _run(
        paymentId,
        () => ref
            .read(refundRequestsRepositoryProvider)
            .create(paymentId, reason: reason, amount: amount),
      );

  Future<void> cancel(String paymentId, String requestId) => _run(
        paymentId,
        () => ref.read(refundRequestsRepositoryProvider).cancel(requestId),
      );

  Future<void> _run(String paymentId, Future<Object?> Function() action) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      try {
        await action();
      } finally {
        // También ante un 409 la lista quedó vieja.
        ref.invalidate(paymentRefundRequestsProvider(paymentId));
      }
    });
  }
}

final refundRequestControllerProvider =
    AsyncNotifierProvider<RefundRequestController, void>(
  RefundRequestController.new,
);
