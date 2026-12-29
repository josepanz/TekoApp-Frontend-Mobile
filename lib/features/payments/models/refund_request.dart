enum RefundRequestStatus {
  pending,
  approved,
  rejected,
  cancelled;

  static RefundRequestStatus fromJson(String value) =>
      values.byName(value.toLowerCase());
}

/// Solicitud de reembolso hecha por el pagador; la decide el staff (ver `openspec/decisions.md`).
class RefundRequest {
  const RefundRequest({
    required this.referenceId,
    required this.paymentReferenceId,
    required this.reason,
    required this.status,
    required this.createdAt,
    this.amount,
    this.decisionReason,
  });

  final String referenceId;
  final String paymentReferenceId;
  final String reason;
  final RefundRequestStatus status;
  final DateTime createdAt;

  /// Nulo: se pidió todo lo reembolsable.
  final double? amount;

  /// Motivo del staff al aprobar o rechazar.
  final String? decisionReason;

  factory RefundRequest.fromJson(Map<String, dynamic> json) {
    return RefundRequest(
      referenceId: json['referenceId'] as String,
      paymentReferenceId: json['paymentReferenceId'] as String,
      reason: json['reason'] as String,
      status: RefundRequestStatus.fromJson(json['status'] as String),
      createdAt: DateTime.parse(json['createdAt'] as String),
      amount: (json['amount'] as num?)?.toDouble(),
      decisionReason: json['decisionReason'] as String?,
    );
  }
}
