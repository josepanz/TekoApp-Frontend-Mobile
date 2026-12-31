import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/mfa_status.dart';
import 'mfa_repository_provider.dart';

final mfaStatusProvider = FutureProvider.autoDispose<MfaStatus>(
  (ref) => ref.watch(mfaRepositoryProvider).fetchStatus(),
);
