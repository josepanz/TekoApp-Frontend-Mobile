/// Espejo de `BudgetLineItemSelectionType` del backend (H-06): cómo participa un ítem en el total.
/// `required` siempre se hace; `optional` lo decide el cliente; `alternative` pertenece a un
/// `alternativeGroup` del que el cliente elige exactamente uno.
enum BudgetLineItemSelectionType {
  required,
  optional,
  alternative;

  factory BudgetLineItemSelectionType.fromJson(String value) {
    return switch (value) {
      'REQUIRED' => BudgetLineItemSelectionType.required,
      'OPTIONAL' => BudgetLineItemSelectionType.optional,
      'ALTERNATIVE' => BudgetLineItemSelectionType.alternative,
      _ =>
        throw ArgumentError('BudgetLineItemSelectionType desconocido: $value'),
    };
  }

  String toJson() {
    return switch (this) {
      BudgetLineItemSelectionType.required => 'REQUIRED',
      BudgetLineItemSelectionType.optional => 'OPTIONAL',
      BudgetLineItemSelectionType.alternative => 'ALTERNATIVE',
    };
  }
}

/// Espejo de `AdditionalBudgetStatus` del backend (solo presupuestos adicionales).
enum AdditionalBudgetStatus {
  pending,
  accepted,
  rejected;

  factory AdditionalBudgetStatus.fromJson(String value) {
    return switch (value) {
      'PENDING' => AdditionalBudgetStatus.pending,
      'ACCEPTED' => AdditionalBudgetStatus.accepted,
      'REJECTED' => AdditionalBudgetStatus.rejected,
      _ => throw ArgumentError('AdditionalBudgetStatus desconocido: $value'),
    };
  }
}

/// Espejo de `BudgetOptionKind` del backend: opción de una propuesta o presupuesto adicional.
enum BudgetOptionKind {
  proposal,
  additional;

  factory BudgetOptionKind.fromJson(String value) {
    return switch (value) {
      'PROPOSAL' => BudgetOptionKind.proposal,
      'ADDITIONAL' => BudgetOptionKind.additional,
      _ => throw ArgumentError('BudgetOptionKind desconocido: $value'),
    };
  }
}
