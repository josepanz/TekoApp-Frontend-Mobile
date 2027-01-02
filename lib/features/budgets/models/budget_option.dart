import 'budget_line_item.dart';
import 'budget_line_item_selection_type.dart';
import 'budget_line_item_type.dart';

/// `BudgetOptions` — recibida del backend, `totalPrice` siempre recalculado server-side. La UI
/// nunca confía en un total calculado solo client-side (ver
/// `openspec/specs/multi-option-quotes.md`, mismo criterio ya aplicado a promociones).
class BudgetOption {
  const BudgetOption({
    required this.referenceId,
    required this.label,
    required this.totalPrice,
    required this.isSelected,
    required this.lineItems,
    double? minTotalPrice,
    double? maxTotalPrice,
    this.kind = BudgetOptionKind.proposal,
    this.additionalStatus,
    this.description,
    this.estimatedHours,
  })  : minTotalPrice = minTotalPrice ?? totalPrice,
        maxTotalPrice = maxTotalPrice ?? totalPrice;

  final String referenceId;
  final String label;
  final String? description;

  /// Total de la selección vigente — siempre el que calculó el backend.
  final double totalPrice;
  final double? estimatedHours;
  final bool isSelected;
  final List<BudgetLineItem> lineItems;

  /// H-06: total mínimo/máximo posible según lo que elija el cliente (calculados por el backend).
  final double minTotalPrice;
  final double maxTotalPrice;

  /// Opción de una propuesta o presupuesto adicional después de aceptar.
  final BudgetOptionKind kind;

  /// Solo en adicionales: pendiente, aceptado o rechazado por el cliente.
  final AdditionalBudgetStatus? additionalStatus;

  /// Si el cliente tiene algo para elegir (opcionales o alternativas).
  bool get hasChoices => lineItems.any(
        (item) => item.selectionType != BudgetLineItemSelectionType.required,
      );

  factory BudgetOption.fromJson(Map<String, dynamic> json) {
    final kind = json['kind'] as String?;
    final additionalStatus = json['additionalStatus'] as String?;
    return BudgetOption(
      minTotalPrice: (json['minTotalPrice'] as num?)?.toDouble(),
      maxTotalPrice: (json['maxTotalPrice'] as num?)?.toDouble(),
      kind: kind == null
          ? BudgetOptionKind.proposal
          : BudgetOptionKind.fromJson(kind),
      additionalStatus: additionalStatus == null
          ? null
          : AdditionalBudgetStatus.fromJson(additionalStatus),
      referenceId: json['referenceId'] as String,
      label: json['label'] as String,
      description: json['description'] as String?,
      totalPrice: (json['totalPrice'] as num).toDouble(),
      estimatedHours: (json['estimatedHours'] as num?)?.toDouble(),
      isSelected: json['isSelected'] as bool,
      lineItems: (json['lineItems'] as List<dynamic>)
          .map((item) => BudgetLineItem.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

/// Ítem de línea todavía sin enviar — estado local del armado en `BudgetBuilderScreen`, antes de
/// que el backend le asigne `referenceId`/recalcule `subtotal`.
class BudgetLineItemDraft {
  BudgetLineItemDraft({
    required this.itemType,
    required this.description,
    required this.quantity,
    required this.unitPrice,
    this.catalogItemReferenceId,
    this.selectionType = BudgetLineItemSelectionType.required,
    this.alternativeGroup = '',
  });

  BudgetLineItemType itemType;
  String? catalogItemReferenceId;
  String description;
  double quantity;
  double unitPrice;
  BudgetLineItemSelectionType selectionType;
  String alternativeGroup;

  double get subtotal => quantity * unitPrice;

  Map<String, dynamic> toJson() {
    return {
      'itemType': itemType.toJson(),
      if (catalogItemReferenceId != null)
        'catalogItemReferenceId': catalogItemReferenceId,
      'description': description,
      'quantity': quantity,
      'unitPrice': unitPrice,
      'selectionType': selectionType.toJson(),
      if (selectionType == BudgetLineItemSelectionType.alternative)
        'alternativeGroup': alternativeGroup.trim(),
    };
  }
}

/// Opción todavía sin enviar — estado local del armado, antes del `PUT` que la persiste.
class BudgetOptionDraft {
  BudgetOptionDraft({
    required this.label,
    this.description,
    this.estimatedHours,
    List<BudgetLineItemDraft>? lineItems,
  }) : lineItems = lineItems ?? [];

  String label;
  String? description;
  double? estimatedHours;
  List<BudgetLineItemDraft> lineItems;

  double get totalPrice =>
      lineItems.fold(0, (sum, item) => sum + item.subtotal);

  /// Rango de la vista previa: sin opcionales y la alternativa más barata / con todo y la más cara.
  ({double min, double max}) get totalRange {
    var min = 0.0;
    var max = 0.0;
    final groups = <String, List<double>>{};
    for (final item in lineItems) {
      switch (item.selectionType) {
        case BudgetLineItemSelectionType.required:
          min += item.subtotal;
          max += item.subtotal;
        case BudgetLineItemSelectionType.optional:
          max += item.subtotal;
        case BudgetLineItemSelectionType.alternative:
          groups.putIfAbsent(item.alternativeGroup.trim(), () => []).add(
                item.subtotal,
              );
      }
    }
    for (final values in groups.values) {
      min += values.reduce((a, b) => a < b ? a : b);
      max += values.reduce((a, b) => a > b ? a : b);
    }
    return (min: min, max: max);
  }

  /// Mismas reglas que valida el backend al guardar; `null` si la opción es válida.
  BudgetDraftIssue? get structureIssue {
    final groups = <String, int>{};
    for (final item in lineItems) {
      if (item.selectionType != BudgetLineItemSelectionType.alternative) {
        continue;
      }
      final group = item.alternativeGroup.trim();
      if (group.isEmpty) return BudgetDraftIssue.groupRequired;
      groups[group] = (groups[group] ?? 0) + 1;
    }
    if (groups.values.any((count) => count < 2)) {
      return BudgetDraftIssue.groupTooSmall;
    }
    if (lineItems.isNotEmpty &&
        lineItems.every(
          (item) => item.selectionType == BudgetLineItemSelectionType.optional,
        )) {
      return BudgetDraftIssue.onlyOptional;
    }
    return null;
  }

  Map<String, dynamic> toJson() {
    return {
      'label': label,
      if (description != null && description!.isNotEmpty)
        'description': description,
      if (estimatedHours != null) 'estimatedHours': estimatedHours,
      'lineItems': lineItems.map((item) => item.toJson()).toList(),
    };
  }
}

/// Problemas de armado detectados localmente (el backend valida lo mismo con 400).
enum BudgetDraftIssue { groupRequired, groupTooSmall, onlyOptional }

/// Selección del cliente (H-06): opcionales marcados y la alternativa de cada grupo. El total que
/// se muestra acá es un ESTIMADO; el definitivo lo devuelve el backend al aceptar.
class BudgetSelection {
  BudgetSelection({Set<String>? optional, Map<String, String>? alternatives})
      : optional = optional ?? <String>{},
        alternatives = alternatives ?? <String, String>{};

  /// Selección inicial: la primera alternativa de cada grupo, sin opcionales.
  factory BudgetSelection.initial(List<BudgetLineItem> lines) {
    final alternatives = <String, String>{};
    for (final line in lines) {
      if (line.selectionType == BudgetLineItemSelectionType.alternative) {
        alternatives.putIfAbsent(
          line.alternativeGroup ?? '',
          () => line.referenceId,
        );
      }
    }
    return BudgetSelection(alternatives: alternatives);
  }

  final Set<String> optional;
  final Map<String, String> alternatives;

  List<String> get referenceIds => [...optional, ...alternatives.values];

  double estimate(List<BudgetLineItem> lines) {
    final chosen = referenceIds.toSet();
    return lines
        .where(
          (line) =>
              line.selectionType == BudgetLineItemSelectionType.required ||
              chosen.contains(line.referenceId),
        )
        .fold(0, (sum, line) => sum + line.subtotal);
  }
}
