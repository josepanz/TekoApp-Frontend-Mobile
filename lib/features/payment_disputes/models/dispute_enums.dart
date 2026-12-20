/// Estado de una disputa — mismo enum `DisputeStatus` de `TekoApp-Backend`.
enum DisputeStatus {
  open,
  underReview,
  resolved,
  rejected,
  withdrawn;

  factory DisputeStatus.fromJson(String value) {
    return switch (value) {
      'OPEN' => DisputeStatus.open,
      'UNDER_REVIEW' => DisputeStatus.underReview,
      'RESOLVED' => DisputeStatus.resolved,
      'REJECTED' => DisputeStatus.rejected,
      'WITHDRAWN' => DisputeStatus.withdrawn,
      _ => throw ArgumentError('DisputeStatus desconocido: $value'),
    };
  }

  /// OPEN/UNDER_REVIEW: mientras exista una, el backend rechaza abrir otra (409).
  bool get isActive =>
      this == DisputeStatus.open || this == DisputeStatus.underReview;
}

/// Motivo de la disputa — mismo enum `DisputeReason` de `TekoApp-Backend`.
enum DisputeReason {
  serviceNotProvided,
  poorServiceQuality,
  overcharge,
  duplicatePayment,
  fraud,
  other;

  factory DisputeReason.fromJson(String value) {
    return switch (value) {
      'SERVICE_NOT_PROVIDED' => DisputeReason.serviceNotProvided,
      'POOR_SERVICE_QUALITY' => DisputeReason.poorServiceQuality,
      'OVERCHARGE' => DisputeReason.overcharge,
      'DUPLICATE_PAYMENT' => DisputeReason.duplicatePayment,
      'FRAUD' => DisputeReason.fraud,
      'OTHER' => DisputeReason.other,
      _ => throw ArgumentError('DisputeReason desconocido: $value'),
    };
  }

  String toJson() {
    return switch (this) {
      DisputeReason.serviceNotProvided => 'SERVICE_NOT_PROVIDED',
      DisputeReason.poorServiceQuality => 'POOR_SERVICE_QUALITY',
      DisputeReason.overcharge => 'OVERCHARGE',
      DisputeReason.duplicatePayment => 'DUPLICATE_PAYMENT',
      DisputeReason.fraud => 'FRAUD',
      DisputeReason.other => 'OTHER',
    };
  }
}

/// Resolución que adjudica el staff — mismo enum `DisputeResolution` de `TekoApp-Backend`.
enum DisputeResolution {
  fullRefund,
  partialRefund,
  noRefund,
  otherRemedy;

  factory DisputeResolution.fromJson(String value) {
    return switch (value) {
      'FULL_REFUND' => DisputeResolution.fullRefund,
      'PARTIAL_REFUND' => DisputeResolution.partialRefund,
      'NO_REFUND' => DisputeResolution.noRefund,
      'OTHER_REMEDY' => DisputeResolution.otherRemedy,
      _ => throw ArgumentError('DisputeResolution desconocida: $value'),
    };
  }
}
