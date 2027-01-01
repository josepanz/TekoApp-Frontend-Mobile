import '../../../l10n/app_localizations.dart';
import '../models/dispute_enums.dart';

String disputeReasonLabel(AppLocalizations l10n, DisputeReason reason) =>
    switch (reason) {
      DisputeReason.serviceNotProvided => l10n.disputeReasonServiceNotProvided,
      DisputeReason.poorServiceQuality => l10n.disputeReasonPoorServiceQuality,
      DisputeReason.overcharge => l10n.disputeReasonOvercharge,
      DisputeReason.duplicatePayment => l10n.disputeReasonDuplicatePayment,
      DisputeReason.fraud => l10n.disputeReasonFraud,
      DisputeReason.other => l10n.disputeReasonOther,
    };

String disputeStatusLabel(AppLocalizations l10n, DisputeStatus status) =>
    switch (status) {
      DisputeStatus.open => l10n.disputeStatusOpen,
      DisputeStatus.underReview => l10n.disputeStatusUnderReview,
      DisputeStatus.resolved => l10n.disputeStatusResolved,
      DisputeStatus.rejected => l10n.disputeStatusRejected,
      DisputeStatus.withdrawn => l10n.disputeStatusWithdrawn,
    };

String disputeResolutionLabel(
  AppLocalizations l10n,
  DisputeResolution resolution,
) =>
    switch (resolution) {
      DisputeResolution.fullRefund => l10n.disputeResolutionFullRefund,
      DisputeResolution.partialRefund => l10n.disputeResolutionPartialRefund,
      DisputeResolution.noRefund => l10n.disputeResolutionNoRefund,
      DisputeResolution.otherRemedy => l10n.disputeResolutionOtherRemedy,
    };
