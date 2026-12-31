import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/api_client/api_client_provider.dart';
import '../data/mfa_repository.dart';
import 'auth_repository_provider.dart';

final mfaRepositoryProvider = Provider<MfaRepository>(
  (ref) => MfaRepository(
    ref.watch(apiClientProvider),
    ref.watch(authRepositoryProvider),
  ),
);
