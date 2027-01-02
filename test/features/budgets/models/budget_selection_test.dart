// Suite: modelos de presupuesto con ítems a elección (H-06).
// Casos: CP-MOB-BUD-101..103 (ver test/qa/casos/CP-BUD.md)
// Tipo: unitaria   Prioridad: P1
// Trazabilidad: matriz S2 H-06; el total definitivo lo calcula el backend.
import 'package:flutter_test/flutter_test.dart';
import 'package:tekoapp_mobile/features/budgets/models/budget_line_item.dart';
import 'package:tekoapp_mobile/features/budgets/models/budget_line_item_selection_type.dart';
import 'package:tekoapp_mobile/features/budgets/models/budget_line_item_type.dart';
import 'package:tekoapp_mobile/features/budgets/models/budget_option.dart';

Map<String, dynamic> _line(
  String id,
  double subtotal, {
  String? selectionType,
  String? group,
}) =>
    {
      'referenceId': id,
      'itemType': 'LABOR',
      'description': id,
      'quantity': 1,
      'unitPrice': subtotal,
      'subtotal': subtotal,
      if (selectionType != null) 'selectionType': selectionType,
      if (group != null) 'alternativeGroup': group,
    };

BudgetLineItemDraft _draft(
  double price,
  BudgetLineItemSelectionType type, [
  String group = '',
]) =>
    BudgetLineItemDraft(
      itemType: BudgetLineItemType.labor,
      description: 'x',
      quantity: 1,
      unitPrice: price,
      selectionType: type,
      alternativeGroup: group,
    );

void main() {
  test(
      'una respuesta sin campos de selección se lee como ítem obligatorio y seleccionado',
      () {
    // Arrange
    final json = _line('base', 100);

    // Act
    final item = BudgetLineItem.fromJson(json);

    // Assert
    expect(item.selectionType, BudgetLineItemSelectionType.required);
    expect(item.isSelected, isTrue);
  });

  test(
      'la selección inicial toma la primera alternativa y el estimado suma los opcionales elegidos',
      () {
    // Arrange
    final lines = [
      BudgetLineItem.fromJson(_line('base', 100, selectionType: 'REQUIRED')),
      BudgetLineItem.fromJson(
        _line('eco', 20, selectionType: 'ALTERNATIVE', group: 'r'),
      ),
      BudgetLineItem.fromJson(
        _line('prem', 80, selectionType: 'ALTERNATIVE', group: 'r'),
      ),
      BudgetLineItem.fromJson(_line('extra', 30, selectionType: 'OPTIONAL')),
    ];

    // Act
    final initial = BudgetSelection.initial(lines);
    final chosen = BudgetSelection(
      optional: {'extra'},
      alternatives: {'r': 'prem'},
    );

    // Assert
    expect(initial.referenceIds, ['eco']);
    expect(initial.estimate(lines), 120);
    expect(chosen.referenceIds, ['extra', 'prem']);
    expect(chosen.estimate(lines), 210);
  });

  test(
      'el borrador valida grupos y opcionales, calcula el rango y manda el grupo solo en alternativas',
      () {
    // Arrange
    final valid = BudgetOptionDraft(
      label: 'Con variantes',
      lineItems: [
        _draft(100, BudgetLineItemSelectionType.required, 'ignorado'),
        _draft(20, BudgetLineItemSelectionType.alternative, 'r'),
        _draft(80, BudgetLineItemSelectionType.alternative, ' r '),
        _draft(30, BudgetLineItemSelectionType.optional),
      ],
    );

    // Act
    final json = valid.toJson();
    final items = json['lineItems'] as List<dynamic>;

    // Assert
    expect(valid.structureIssue, isNull);
    expect(valid.totalRange, (min: 120.0, max: 210.0));
    expect((items[0] as Map)['selectionType'], 'REQUIRED');
    expect((items[0] as Map).containsKey('alternativeGroup'), isFalse);
    expect((items[2] as Map)['alternativeGroup'], 'r');
    expect(
      BudgetOptionDraft(
        label: 'x',
        lineItems: [_draft(1, BudgetLineItemSelectionType.alternative)],
      ).structureIssue,
      BudgetDraftIssue.groupRequired,
    );
    expect(
      BudgetOptionDraft(
        label: 'x',
        lineItems: [
          _draft(1, BudgetLineItemSelectionType.required),
          _draft(1, BudgetLineItemSelectionType.alternative, 'g'),
        ],
      ).structureIssue,
      BudgetDraftIssue.groupTooSmall,
    );
    expect(
      BudgetOptionDraft(
        label: 'x',
        lineItems: [_draft(1, BudgetLineItemSelectionType.optional)],
      ).structureIssue,
      BudgetDraftIssue.onlyOptional,
    );
  });
}
