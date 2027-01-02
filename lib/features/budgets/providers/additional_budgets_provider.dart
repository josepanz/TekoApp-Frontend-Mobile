import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../services/providers/service_detail_provider.dart';
import '../models/budget_option.dart';
import 'budgets_repository_provider.dart';

/// Presupuestos adicionales de un servicio (H-06) — cliente dueño o profesional asignado.
final additionalBudgetsProvider = FutureProvider.autoDispose
    .family<List<BudgetOption>, String>((ref, serviceId) {
  return ref.watch(budgetsRepositoryProvider).fetchAdditionalBudgets(serviceId);
});

/// Modo profesional: enviar un presupuesto adicional con el servicio aceptado o en curso.
class SubmitAdditionalBudgetController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> submit(String serviceId, BudgetOptionDraft draft) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref
          .read(budgetsRepositoryProvider)
          .createAdditionalBudget(serviceId, draft);
      ref.invalidate(additionalBudgetsProvider(serviceId));
    });
  }
}

final submitAdditionalBudgetControllerProvider =
    AsyncNotifierProvider<SubmitAdditionalBudgetController, void>(
  SubmitAdditionalBudgetController.new,
);

/// Modo cliente: aceptar (con la selección) o rechazar un presupuesto adicional. El monto del
/// servicio solo suma lo aceptado.
class AnswerAdditionalBudgetController extends AsyncNotifier<void> {
  @override
  FutureOr<void> build() {}

  Future<void> answer(
    String serviceId,
    String budgetReferenceId, {
    required bool accept,
    List<String>? selectedItemReferenceIds,
  }) async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      await ref.read(budgetsRepositoryProvider).answerAdditionalBudget(
            serviceId,
            budgetReferenceId,
            accept: accept,
            selectedItemReferenceIds: selectedItemReferenceIds,
          );
    });
    // También tras un 409 (ya respondido): se refresca el estado real.
    ref.invalidate(additionalBudgetsProvider(serviceId));
    ref.invalidate(serviceDetailProvider(serviceId));
  }
}

final answerAdditionalBudgetControllerProvider =
    AsyncNotifierProvider<AnswerAdditionalBudgetController, void>(
  AnswerAdditionalBudgetController.new,
);
