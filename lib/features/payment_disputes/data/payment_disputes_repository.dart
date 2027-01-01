import 'package:dio/dio.dart';

import '../../../core/api_client/api_client.dart';
import '../../../core/api_client/backend_error_message.dart';
import '../models/dispute.dart';
import '../models/dispute_enums.dart';
import '../models/dispute_failure.dart';

/// `/payments/:id/disputes` — `:id` es el `referenceId` (UUID) del pago. Mismas rutas que usa el
/// portal web (`features/disputes/api.ts`); la cola y adjudicación (`/admin/disputes`) son solo de
/// staff y no existen en esta app.
class PaymentDisputesRepository {
  PaymentDisputesRepository(this._apiClient);

  final ApiClient _apiClient;

  /// Historial de disputas de UN pago (cliente o profesional del pago), sin paginar. La respuesta
  /// es `{ data: [...] }` (el envelope ya viene desenvuelto).
  Future<List<Dispute>> fetchForPayment(String paymentReferenceId) async {
    try {
      final response = await _apiClient.raw.get<Map<String, dynamic>>(
        '/payments/$paymentReferenceId/disputes',
      );
      final items = (response.data?['data'] as List<dynamic>?) ?? const [];
      return items
          .map((json) => Dispute.fromJson(json as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw _classify(error);
    }
  }

  /// Solo un pago COMPLETED/PARTIAL_REFUNDED y sin otra disputa OPEN/UNDER_REVIEW (409). La
  /// descripción pide 10..2000 caracteres (el backend lo valida, la UI lo adelanta).
  Future<Dispute> open(
    String paymentReferenceId, {
    required DisputeReason reason,
    required String description,
  }) async {
    try {
      final response = await _apiClient.raw.post<Map<String, dynamic>>(
        '/payments/$paymentReferenceId/disputes',
        data: {'reason': reason.toJson(), 'description': description},
      );
      return Dispute.fromJson(response.data!);
    } on DioException catch (error) {
      throw _classify(error);
    }
  }

  /// Solo quien la abrió y solo mientras sigue OPEN (409 si el staff ya la tomó).
  Future<Dispute> withdraw(
    String paymentReferenceId,
    String disputeReferenceId,
  ) async {
    try {
      final response = await _apiClient.raw.post<Map<String, dynamic>>(
        '/payments/$paymentReferenceId/disputes/$disputeReferenceId/withdraw',
      );
      return Dispute.fromJson(response.data!);
    } on DioException catch (error) {
      throw _classify(error);
    }
  }

  DisputeFailure _classify(DioException error) {
    final statusCode = error.response?.statusCode;
    final backendMessage = extractBackendMessage(error);
    if (statusCode == 409) return DisputeConflictFailure(backendMessage);
    if (statusCode != null && statusCode >= 400 && statusCode < 500) {
      return DisputeValidationFailure(backendMessage);
    }
    return const DisputeServiceUnavailableFailure();
  }
}
