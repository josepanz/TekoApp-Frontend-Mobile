import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client/api_client_provider.dart';
import '../data/refund_requests_repository.dart';
import '../models/refund_request.dart';

final refundRequestsRepositoryProvider =
    Provider<RefundRequestsRepository>((ref) {
  return RefundRequestsRepository(ref.watch(apiClientProvider));
});

/// Solicitudes propias de un pago (por su `referenceId`), la más reciente primero.
final paymentRefundRequestsProvider = FutureProvider.autoDispose
    .family<List<RefundRequest>, String>((ref, paymentId) async {
  final all = await ref.watch(refundRequestsRepositoryProvider).fetchMine();
  return all.where((r) => r.paymentReferenceId == paymentId).toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
});
