import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/mode/app_mode.dart';
import '../../../core/mode/app_mode_provider.dart';
import '../models/payment.dart';
import 'payments_repository_provider.dart';

/// Historial de pagos propios (`GET /payments/me`, los que hizo el usuario). El backend no expone
/// al profesional los pagos recibidos: en modo profesional la lista queda vacía y la pantalla lo
/// explica (ver `openspec/decisions.md`).
final paymentHistoryProvider = FutureProvider.autoDispose<List<Payment>>((
  ref,
) async {
  if (ref.watch(appModeProvider) == AppMode.professional) return const [];
  return ref.watch(paymentsRepositoryProvider).fetchMyPayments();
});
