import '../../services/models/request_status.dart';
import '../../services/models/service.dart';
import '../../services/models/service_request.dart';

/// Base sobre la que el servidor calcula el monto a pagar (y sobre la que se aplica el cupón).
/// Espejo de `PaymentsService.resolvePaymentAmount` del backend (DEF-BE-058), mismo orden:
///   `finalAmount` -> precio de la oferta ACEPTADA (la más reciente) -> `fixedPrice` -> `totalAmount`.
/// Si la oferta aceptada no declaró precio se sigue con `fixedPrice` (igual que el servidor).
/// Devuelve `null` si ninguna fuente tiene monto (el servidor respondería SERVICE_AMOUNT_UNKNOWN).
double? resolvePayableBaseAmount(
  Service service,
  List<ServiceRequest> requests,
) {
  final finalAmount = service.finalAmount;
  if (finalAmount != null) return finalAmount;

  final accepted = requests
      .where((request) => request.status == RequestStatus.accepted)
      .toList()
    ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  final offerPrice = accepted.isEmpty ? null : accepted.first.proposedPrice;
  return offerPrice ?? service.fixedPrice ?? service.totalAmount;
}
