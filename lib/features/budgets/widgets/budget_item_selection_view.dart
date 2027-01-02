import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../models/budget_line_item.dart';
import '../models/budget_line_item_selection_type.dart';
import '../models/budget_option.dart';

/// H-06: el cliente elige qué se hace. Los obligatorios se muestran incluidos, cada grupo de
/// alternativas es un `RadioGroup` (una sola) y los opcionales son checkboxes. El total es un
/// ESTIMADO local: el definitivo lo devuelve el backend al aceptar.
class BudgetItemSelectionView extends StatelessWidget {
  const BudgetItemSelectionView({
    super.key,
    required this.lines,
    required this.selection,
    required this.onChanged,
  });

  final List<BudgetLineItem> lines;
  final BudgetSelection selection;
  final ValueChanged<BudgetSelection> onChanged;

  String _lineLabel(BudgetLineItem line) =>
      '${line.description} — Gs. ${line.subtotal.round()}';

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final textTheme = Theme.of(context).textTheme;
    final required = lines
        .where((l) => l.selectionType == BudgetLineItemSelectionType.required)
        .toList();
    final optional = lines
        .where((l) => l.selectionType == BudgetLineItemSelectionType.optional)
        .toList();
    final groups = <String, List<BudgetLineItem>>{};
    for (final line in lines) {
      if (line.selectionType == BudgetLineItemSelectionType.alternative) {
        groups.putIfAbsent(line.alternativeGroup ?? '', () => []).add(line);
      }
    }

    // Material propio: dentro de un `TekoCard` (DecoratedBox con fondo) los ListTile necesitan
    // su ancestro Material para pintar la tinta y el fondo.
    return Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (required.isNotEmpty) ...[
            Semantics(
              header: true,
              child: Text(
                l10n.budgetSelectionRequiredTitle,
                style: textTheme.titleSmall,
              ),
            ),
            for (final line in required)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Text(_lineLabel(line)),
              ),
            const SizedBox(height: 12),
          ],
          for (final entry in groups.entries) ...[
            Semantics(
              header: true,
              child: Text(
                l10n.budgetSelectionChooseOne(entry.key),
                style: textTheme.titleSmall,
              ),
            ),
            RadioGroup<String>(
              groupValue: selection.alternatives[entry.key],
              onChanged: (value) {
                if (value == null) return;
                onChanged(
                  BudgetSelection(
                    optional: {...selection.optional},
                    alternatives: {...selection.alternatives, entry.key: value},
                  ),
                );
              },
              child: Column(
                children: [
                  for (final line in entry.value)
                    RadioListTile<String>(
                      key: Key('budget_selection_radio_${line.referenceId}'),
                      value: line.referenceId,
                      contentPadding: EdgeInsets.zero,
                      title: Text(_lineLabel(line)),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
          ],
          if (optional.isNotEmpty) ...[
            Semantics(
              header: true,
              child: Text(
                l10n.budgetSelectionOptionalTitle,
                style: textTheme.titleSmall,
              ),
            ),
            for (final line in optional)
              CheckboxListTile(
                key: Key('budget_selection_check_${line.referenceId}'),
                value: selection.optional.contains(line.referenceId),
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                title: Text(_lineLabel(line)),
                onChanged: (checked) {
                  final next = {...selection.optional};
                  if (checked ?? false) {
                    next.add(line.referenceId);
                  } else {
                    next.remove(line.referenceId);
                  }
                  onChanged(
                    BudgetSelection(
                      optional: next,
                      alternatives: {...selection.alternatives},
                    ),
                  );
                },
              ),
            const SizedBox(height: 12),
          ],
          Semantics(
            liveRegion: true,
            child: Text(
              l10n.budgetSelectionEstimate(selection.estimate(lines).round()),
              style: textTheme.titleMedium,
            ),
          ),
          Text(l10n.budgetSelectionEstimateHint, style: textTheme.bodySmall),
        ],
      ),
    );
  }
}

/// Renglón de un presupuesto con su tipo; con el presupuesto ya aceptado marca, con texto, lo que
/// quedó afuera (el estado no depende solo del color).
class BudgetLineItemSummaryRow extends StatelessWidget {
  const BudgetLineItemSummaryRow({
    super.key,
    required this.item,
    required this.showSelection,
  });

  final BudgetLineItem item;
  final bool showSelection;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final style = Theme.of(context).textTheme.bodySmall;
    final excluded = showSelection && !item.isSelected;
    final tags = [
      if (item.selectionType == BudgetLineItemSelectionType.optional)
        l10n.budgetLineOptionalTag,
      if (item.selectionType == BudgetLineItemSelectionType.alternative)
        l10n.budgetLineAlternativeTag(item.alternativeGroup ?? ''),
      if (excluded) l10n.budgetLineNotIncluded,
    ];
    final decoration = excluded ? TextDecoration.lineThrough : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${item.description} (${item.quantity})',
                  style: style?.copyWith(decoration: decoration),
                ),
                if (tags.isNotEmpty) Text(tags.join(' · '), style: style),
              ],
            ),
          ),
          Text(
            item.subtotal.round().toString(),
            style: style?.copyWith(decoration: decoration),
          ),
        ],
      ),
    );
  }
}
