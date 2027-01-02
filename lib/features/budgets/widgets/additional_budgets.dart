import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/mode/app_mode.dart';
import '../../../core/mode/app_mode_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/teko_badge.dart';
import '../../../shared/widgets/teko_button.dart';
import '../../../shared/widgets/teko_card.dart';
import '../../../shared/widgets/teko_toast.dart';
import '../../services/models/service.dart';
import '../../services/models/service_status.dart';
import '../models/budget_failure.dart';
import '../models/budget_line_item_selection_type.dart';
import '../models/budget_line_item_type.dart';
import '../models/budget_option.dart';
import '../providers/additional_budgets_provider.dart';
import '../providers/material_catalog_provider.dart';
import 'budget_builder_screen.dart';
import 'budget_item_selection_view.dart';

bool _canSendOrAnswer(ServiceStatus status) =>
    status == ServiceStatus.accepted || status == ServiceStatus.inProgress;

/// Sección del detalle del servicio (H-06): presupuestos adicionales después de aceptar. En modo
/// cliente se aceptan (total o parcialmente) o rechazan; en modo profesional se ve su estado y se
/// abre el armado de uno nuevo. El monto del servicio solo cambia con lo aceptado.
class AdditionalBudgetsSection extends ConsumerWidget {
  const AdditionalBudgetsSection({super.key, required this.service});

  final Service service;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final isProfessional = ref.watch(appModeProvider) == AppMode.professional;
    final budgetsAsync =
        ref.watch(additionalBudgetsProvider(service.referenceId));
    final canAct = _canSendOrAnswer(service.status);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.additionalBudgetsTitle,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(
          l10n.servicePriceLockedNote,
          style: Theme.of(context).textTheme.bodySmall,
        ),
        const SizedBox(height: 8),
        if (isProfessional && canAct) ...[
          TekoButton(
            key: const Key('additional_budget_send_button'),
            semanticsIdentifier: 'services.detail.additional_budget_button',
            label: l10n.additionalBudgetSendButton,
            variant: TekoButtonVariant.outline,
            onPressed: () => context.push(
              '/servicios/${service.referenceId}/adicional',
              extra: service.categoryId,
            ),
          ),
          const SizedBox(height: 8),
        ],
        switch (budgetsAsync) {
          AsyncData(:final value) => Column(
              children: [
                if (!isProfessional && value.isNotEmpty) ...[
                  Text(l10n.additionalBudgetsClientHint),
                  const SizedBox(height: 8),
                ],
                for (final budget in value) ...[
                  _AdditionalBudgetCard(
                    serviceId: service.referenceId,
                    budget: budget,
                    canAnswer: !isProfessional && canAct,
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ),
          AsyncError() => Text(l10n.additionalBudgetsLoadError),
          _ => const Center(child: CircularProgressIndicator()),
        },
      ],
    );
  }
}

class AdditionalBudgetStatusBadge extends StatelessWidget {
  const AdditionalBudgetStatusBadge({super.key, required this.status});

  final AdditionalBudgetStatus status;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return switch (status) {
      AdditionalBudgetStatus.pending => TekoBadge(
          label: l10n.additionalBudgetStatusPending,
          variant: TekoBadgeVariant.warning,
        ),
      AdditionalBudgetStatus.accepted => TekoBadge(
          label: l10n.additionalBudgetStatusAccepted,
          variant: TekoBadgeVariant.success,
        ),
      AdditionalBudgetStatus.rejected => TekoBadge(
          label: l10n.additionalBudgetStatusRejected,
        ),
    };
  }
}

class _AdditionalBudgetCard extends ConsumerStatefulWidget {
  const _AdditionalBudgetCard({
    required this.serviceId,
    required this.budget,
    required this.canAnswer,
  });

  final String serviceId;
  final BudgetOption budget;
  final bool canAnswer;

  @override
  ConsumerState<_AdditionalBudgetCard> createState() =>
      _AdditionalBudgetCardState();
}

class _AdditionalBudgetCardState extends ConsumerState<_AdditionalBudgetCard> {
  late BudgetSelection _selection =
      BudgetSelection.initial(widget.budget.lineItems);

  Future<void> _answer({required bool accept}) async {
    final budget = widget.budget;
    await ref.read(answerAdditionalBudgetControllerProvider.notifier).answer(
          widget.serviceId,
          budget.referenceId,
          accept: accept,
          selectedItemReferenceIds:
              accept && budget.hasChoices ? _selection.referenceIds : null,
        );
    if (!mounted) return;
    final state = ref.read(answerAdditionalBudgetControllerProvider);
    if (state.hasError) {
      final l10n = AppLocalizations.of(context)!;
      TekoToast.show(
        context,
        state.error is BudgetConflictFailure
            ? l10n.additionalBudgetAlreadyAnswered
            : l10n.additionalBudgetAnswerError,
        variant: TekoToastVariant.error,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final budget = widget.budget;
    final status = budget.additionalStatus ?? AdditionalBudgetStatus.pending;
    final pending = status == AdditionalBudgetStatus.pending;
    final answering =
        ref.watch(answerAdditionalBudgetControllerProvider).isLoading;
    final selecting = pending && widget.canAnswer && budget.hasChoices;

    return TekoCard(
      key: Key('additional_budget_${budget.referenceId}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  budget.label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              AdditionalBudgetStatusBadge(status: status),
            ],
          ),
          if (budget.description != null) Text(budget.description!),
          const SizedBox(height: 8),
          if (selecting)
            BudgetItemSelectionView(
              lines: budget.lineItems,
              selection: _selection,
              onChanged: (next) => setState(() => _selection = next),
            )
          else ...[
            for (final item in budget.lineItems)
              BudgetLineItemSummaryRow(
                item: item,
                showSelection: status == AdditionalBudgetStatus.accepted,
              ),
            const SizedBox(height: 4),
            Text(
              status == AdditionalBudgetStatus.accepted
                  ? l10n.additionalBudgetAcceptedTotal(
                      budget.totalPrice.round(),
                    )
                  : l10n.budgetOptionTotal(budget.totalPrice.round()),
            ),
          ],
          if (pending && widget.canAnswer) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: TekoButton(
                    key: Key('additional_budget_accept_${budget.referenceId}'),
                    semanticsIdentifier: 'services.detail.additional_accept',
                    label: budget.hasChoices
                        ? l10n.budgetSelectionConfirm
                        : l10n.additionalBudgetAccept,
                    loading: answering,
                    onPressed: answering ? null : () => _answer(accept: true),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TekoButton(
                    key: Key('additional_budget_reject_${budget.referenceId}'),
                    semanticsIdentifier: 'services.detail.additional_reject',
                    label: l10n.additionalBudgetReject,
                    variant: TekoButtonVariant.outline,
                    onPressed: answering ? null : () => _answer(accept: false),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// Armado de un presupuesto adicional (modo profesional, H-06): mismo editor de renglones que las
/// opciones de una propuesta. El precio pactado no se edita.
class AdditionalBudgetScreen extends ConsumerStatefulWidget {
  const AdditionalBudgetScreen({
    super.key,
    required this.serviceId,
    required this.categoryId,
  });

  final String serviceId;
  final int categoryId;

  @override
  ConsumerState<AdditionalBudgetScreen> createState() =>
      _AdditionalBudgetScreenState();
}

class _AdditionalBudgetScreenState
    extends ConsumerState<AdditionalBudgetScreen> {
  BudgetOptionDraft? _draft;

  BudgetOptionDraft _ensureDraft(AppLocalizations l10n) =>
      _draft ??= BudgetOptionDraft(
        label: l10n.additionalBudgetDefaultLabel,
        lineItems: [
          BudgetLineItemDraft(
            itemType: BudgetLineItemType.labor,
            description: '',
            quantity: 1,
            unitPrice: 0,
          ),
        ],
      );

  Future<void> _submit(BudgetOptionDraft draft) async {
    await ref
        .read(submitAdditionalBudgetControllerProvider.notifier)
        .submit(widget.serviceId, draft);
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    final state = ref.read(submitAdditionalBudgetControllerProvider);
    if (state.hasError) {
      final error = state.error;
      TekoToast.show(
        context,
        error is BudgetValidationFailure && error.backendMessage != null
            ? error.backendMessage!
            : l10n.additionalBudgetSendError,
        variant: TekoToastVariant.error,
      );
      return;
    }
    TekoToast.show(
      context,
      l10n.additionalBudgetSent,
      variant: TekoToastVariant.success,
    );
    Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final draft = _ensureDraft(l10n);
    final catalog =
        ref.watch(materialCatalogProvider(widget.categoryId)).valueOrNull;
    final submitState = ref.watch(submitAdditionalBudgetControllerProvider);
    final canSubmit = draft.label.trim().isNotEmpty &&
        draft.lineItems.isNotEmpty &&
        draft.lineItems.every(
          (item) => item.description.trim().isNotEmpty && item.quantity > 0,
        ) &&
        draft.structureIssue == null;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.additionalBudgetScreenTitle)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(l10n.additionalBudgetProHint),
          const SizedBox(height: 12),
          BudgetOptionEditor(
            draft: draft,
            catalog: catalog ?? const [],
            onChanged: () => setState(() {}),
          ),
          const SizedBox(height: 24),
          TekoButton(
            key: const Key('additional_budget_submit_button'),
            semanticsIdentifier: 'budgets.additional.submit_button',
            label: l10n.additionalBudgetSubmit,
            loading: submitState.isLoading,
            onPressed: (!canSubmit || submitState.isLoading)
                ? null
                : () => _submit(draft),
          ),
        ],
      ),
    );
  }
}
