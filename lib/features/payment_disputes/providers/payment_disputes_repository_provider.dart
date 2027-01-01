import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client/api_client_provider.dart';
import '../data/payment_disputes_repository.dart';

final paymentDisputesRepositoryProvider =
    Provider<PaymentDisputesRepository>((ref) {
  return PaymentDisputesRepository(ref.watch(apiClientProvider));
});
