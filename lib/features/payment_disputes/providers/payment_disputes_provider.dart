import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/dispute.dart';
import 'payment_disputes_repository_provider.dart';

/// Disputas de un pago (por su `referenceId`).
final paymentDisputesProvider =
    FutureProvider.autoDispose.family<List<Dispute>, String>((ref, paymentId) {
  return ref
      .watch(paymentDisputesRepositoryProvider)
      .fetchForPayment(paymentId);
});
