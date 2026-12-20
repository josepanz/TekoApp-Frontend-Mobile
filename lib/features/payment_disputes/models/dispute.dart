import 'dispute_enums.dart';

/// `DisputePartyResponseDTO` — quién abrió / quién adjudicó la disputa, sin el `id` interno.
class DisputeParty {
  const DisputeParty({
    required this.referenceId,
    required this.firstName,
    required this.lastName,
  });

  final String referenceId;
  final String firstName;
  final String lastName;

  String get fullName => '$firstName $lastName'.trim();

  factory DisputeParty.fromJson(Map<String, dynamic> json) {
    return DisputeParty(
      referenceId: json['referenceId'] as String,
      firstName: json['firstName'] as String,
      lastName: json['lastName'] as String,
    );
  }
}

/// `DisputeResponseDTO` — disputa de un pago (cliente o profesional pueden abrirla). Se identifica
/// siempre por `referenceId` (UUID), nunca por un id interno.
class Dispute {
  const Dispute({
    required this.referenceId,
    required this.paymentReferenceId,
    required this.reason,
    required this.description,
    required this.status,
    required this.openedBy,
    required this.createdAt,
    this.evidenceKeys = const [],
    this.adjudicatedBy,
    this.resolution,
    this.resolutionNotes,
    this.refundAmount,
    this.resolvedAt,
  });

  final String referenceId;
  final String paymentReferenceId;
  final DisputeReason reason;
  final String description;
  final List<String> evidenceKeys;
  final DisputeStatus status;
  final DisputeParty openedBy;
  final DisputeParty? adjudicatedBy;
  final DisputeResolution? resolution;
  final String? resolutionNotes;

  /// Solo con `FULL_REFUND`/`PARTIAL_REFUND`.
  final double? refundAmount;
  final DateTime? resolvedAt;
  final DateTime createdAt;

  factory Dispute.fromJson(Map<String, dynamic> json) {
    final adjudicatedBy = json['adjudicatedBy'];
    final resolution = json['resolution'];
    final resolvedAt = json['resolvedAt'];
    return Dispute(
      referenceId: json['referenceId'] as String,
      paymentReferenceId: json['paymentReferenceId'] as String,
      reason: DisputeReason.fromJson(json['reason'] as String),
      description: json['description'] as String,
      evidenceKeys: (json['evidenceKeys'] as List<dynamic>? ?? const [])
          .map((e) => e as String)
          .toList(),
      status: DisputeStatus.fromJson(json['status'] as String),
      openedBy: DisputeParty.fromJson(json['openedBy'] as Map<String, dynamic>),
      adjudicatedBy: adjudicatedBy is Map<String, dynamic>
          ? DisputeParty.fromJson(adjudicatedBy)
          : null,
      resolution:
          resolution is String ? DisputeResolution.fromJson(resolution) : null,
      resolutionNotes: json['resolutionNotes'] as String?,
      refundAmount: (json['refundAmount'] as num?)?.toDouble(),
      resolvedAt: resolvedAt is String ? DateTime.parse(resolvedAt) : null,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }
}
