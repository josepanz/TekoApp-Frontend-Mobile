import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/teko_toast.dart';
import '../../../shared/widgets/async_state_view.dart';
import '../../../shared/widgets/teko_skeleton.dart';
import '../../../shared/widgets/teko_button.dart';
import '../../../shared/widgets/teko_card.dart';
import '../../legal_consents/models/consent_declined_failure.dart';
import '../../ratings/models/rating_failure.dart';
import '../../ratings/models/rating_type.dart';
import '../../ratings/providers/rate_controller_provider.dart';
import '../../ratings/providers/service_ratings_provider.dart';
import '../../ratings/widgets/rate_dialog.dart';
import '../models/service.dart';
import '../models/service_failure.dart';
import '../models/service_status.dart';
import '../providers/my_professional_services_provider.dart';
import '../providers/service_transition_controller_provider.dart';
import 'service_status_badge.dart';

/// Modo profesional: mis servicios asignados, con acción de marcar en progreso/completado (ver
/// `openspec/changes/0003-services-marketplace-core.md`).
class ProfessionalServicesScreen extends ConsumerStatefulWidget {
  const ProfessionalServicesScreen({super.key});

  @override
  ConsumerState<ProfessionalServicesScreen> createState() =>
      _ProfessionalServicesScreenState();
}

class _ProfessionalServicesScreenState
    extends ConsumerState<ProfessionalServicesScreen> {
  String? _actingServiceId;

  Future<void> _start(String serviceId) => _run(
        serviceId,
        () => ref
            .read(serviceTransitionControllerProvider.notifier)
            .start(serviceId),
      );

  Future<void> _complete(String serviceId) => _run(
        serviceId,
        () => ref
            .read(serviceTransitionControllerProvider.notifier)
            .complete(serviceId),
      );

  Future<void> _run(String serviceId, Future<void> Function() action) async {
    setState(() => _actingServiceId = serviceId);
    await action();
    if (!mounted) return;

    final state = ref.read(serviceTransitionControllerProvider);
    if (state.hasError) {
      final l10n = AppLocalizations.of(context)!;
      final message = switch (state.error) {
        ServiceConflictFailure() => l10n.professionalServicesConflict,
        _ => l10n.professionalServicesError,
      };
      TekoToast.show(context, message, variant: TekoToastVariant.error);
    }
    setState(() => _actingServiceId = null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final servicesAsync = ref.watch(myProfessionalServicesProvider);
    final services = servicesAsync.valueOrNull;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.professionalServicesTitle)),
      body: AsyncStateView<List<Service>>(
        isLoading: servicesAsync.isLoading,
        loadingBuilder: (_) => const TekoSkeleton.list(),
        hasError: servicesAsync.hasError,
        data: services,
        isEmpty: services != null && services.isEmpty,
        errorMessage: l10n.professionalServicesLoadError,
        emptyMessage: l10n.professionalServicesEmpty,
        emptyIcon: Icons.work_outline,
        builder: (context, services) => ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: services.length,
          separatorBuilder: (context, index) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final service = services[index];
            final isActing = _actingServiceId == service.referenceId;
            return TekoCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          service.title,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                      ),
                      ServiceStatusBadge(status: service.status),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(service.address),
                  if (service.status == ServiceStatus.accepted ||
                      service.status == ServiceStatus.inProgress) ...[
                    const SizedBox(height: 12),
                    TekoButton(
                      key: Key('service_transition_${service.referenceId}'),
                      label: service.status == ServiceStatus.accepted
                          ? l10n.professionalServicesStart
                          : l10n.professionalServicesComplete,
                      loading: isActing,
                      onPressed: isActing
                          ? null
                          : () => service.status == ServiceStatus.accepted
                              ? _start(service.referenceId)
                              : _complete(service.referenceId),
                    ),
                  ],
                  if (service.status == ServiceStatus.completed) ...[
                    const SizedBox(height: 12),
                    _RateClientButton(service: service),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Botón "calificar cliente" — se oculta si ya existe una calificación `PROFESSIONAL_TO_CLIENT`
/// para este servicio (mismo criterio que `_RateProfessionalButton` en `service_detail_screen.dart`).
class _RateClientButton extends ConsumerWidget {
  const _RateClientButton({required this.service});

  final Service service;

  Future<void> _rate(BuildContext context, WidgetRef ref) async {
    final result = await showRateDialog(context);
    if (result == null || !context.mounted) return;
    final (stars, comment) = result;

    await ref.read(rateControllerProvider.notifier).rateClient(
          clientReferenceId: service.client.referenceId,
          serviceId: service.referenceId,
          rating: stars,
          comment: comment,
        );
    if (!context.mounted) return;

    final l10n = AppLocalizations.of(context)!;
    final state = ref.read(rateControllerProvider);
    final message = switch (state.error) {
      null => l10n.ratingSuccessMessage,
      RatingValidationFailure(:final backendMessage) =>
        backendMessage ?? l10n.ratingError,
      ConsentDeclinedFailure() => l10n.userContentConsentDeclined,
      _ => l10n.ratingError,
    };
    TekoToast.show(
      context,
      message,
      variant: state.error == null
          ? TekoToastVariant.success
          : TekoToastVariant.error,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final ratingsAsync = ref.watch(serviceRatingsProvider(service.referenceId));
    final alreadyRated = ratingsAsync.valueOrNull?.any(
      (rating) => rating.type == RatingType.professionalToClient,
    );
    if (alreadyRated != false) {
      return const SizedBox.shrink();
    }

    final rateState = ref.watch(rateControllerProvider);
    return TekoButton(
      key: Key('rate_client_button_${service.referenceId}'),
      label: l10n.rateClientButton,
      variant: TekoButtonVariant.outline,
      loading: rateState.isLoading,
      onPressed: rateState.isLoading ? null : () => _rate(context, ref),
    );
  }
}
