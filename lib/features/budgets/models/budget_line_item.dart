import 'budget_line_item_selection_type.dart';
import 'budget_line_item_type.dart';

/// `BudgetLineItems` — recibido del backend, ya con `subtotal` recalculado server-side.
class BudgetLineItem {
  const BudgetLineItem({
    required this.referenceId,
    required this.itemType,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
    this.selectionType = BudgetLineItemSelectionType.required,
    this.isSelected = true,
    this.alternativeGroup,
    this.catalogItemReferenceId,
  });

  final String referenceId;
  final BudgetLineItemType itemType;
  final String? catalogItemReferenceId;
  final String description;
  final double quantity;
  final double unitPrice;
  final double subtotal;

  /// H-06: obligatorio, opcional o alternativa de un grupo.
  final BudgetLineItemSelectionType selectionType;

  /// Solo en alternativas: el cliente elige una por grupo.
  final String? alternativeGroup;

  /// Si el ítem entra en la selección vigente (la que usa `BudgetOption.totalPrice`).
  final bool isSelected;

  factory BudgetLineItem.fromJson(Map<String, dynamic> json) {
    final selectionType = json['selectionType'] as String?;
    return BudgetLineItem(
      referenceId: json['referenceId'] as String,
      itemType: BudgetLineItemType.fromJson(json['itemType'] as String),
      catalogItemReferenceId: json['catalogItemReferenceId'] as String?,
      description: json['description'] as String,
      quantity: (json['quantity'] as num).toDouble(),
      unitPrice: (json['unitPrice'] as num).toDouble(),
      subtotal: (json['subtotal'] as num).toDouble(),
      // Respuestas anteriores a H-06 no traen estos campos: el ítem es obligatorio.
      selectionType: selectionType == null
          ? BudgetLineItemSelectionType.required
          : BudgetLineItemSelectionType.fromJson(selectionType),
      alternativeGroup: json['alternativeGroup'] as String?,
      isSelected: json['isSelected'] as bool? ?? true,
    );
  }
}
