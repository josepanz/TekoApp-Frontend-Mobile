import 'package:dio/dio.dart';

import '../../../core/api_client/api_client.dart';
import '../../../core/api_client/backend_error_message.dart';
import '../models/payment_failure.dart';
import '../models/refund_request.dart';

/// Solicitudes de reembolso propias. El reembolso en sí es una acción de staff: la app solo
/// solicita, consulta y cancela (ver `openspec/decisions.md`).
class RefundRequestsRepository {
  RefundRequestsRepository(this._apiClient);

  final ApiClient _apiClient;

  static const _pageSize = 100;

  /// Todas las solicitudes propias: el endpoint es paginado y no filtra por pago.
  Future<List<RefundRequest>> fetchMine() async {
    try {
      final requests = <RefundRequest>[];
      var page = 1;
      var totalPages = 1;
      do {
        final response = await _apiClient.raw.get<Map<String, dynamic>>(
          '/refund-requests/me',
          queryParameters: {'page': page, 'pageSize': _pageSize},
        );
        final items = response.data?['data'] as List<dynamic>? ?? const [];
        requests.addAll(
          items.map(
            (json) => RefundRequest.fromJson(json as Map<String, dynamic>),
          ),
        );
        final pagination =
            response.data?['pagination'] as Map<String, dynamic>?;
        totalPages = (pagination?['totalPages'] as num?)?.toInt() ?? 1;
        page++;
      } while (page <= totalPages);
      return requests;
    } on DioException catch (error) {
      throw _classify(error);
    }
  }

  /// Sin [amount] se solicita todo lo reembolsable.
  Future<RefundRequest> create(
    String paymentReferenceId, {
    required String reason,
    double? amount,
  }) async {
    try {
      final response = await _apiClient.raw.post<Map<String, dynamic>>(
        '/payments/$paymentReferenceId/refund-requests',
        data: {'reason': reason, if (amount != null) 'amount': amount},
      );
      return RefundRequest.fromJson(response.data!);
    } on DioException catch (error) {
      throw _classify(error);
    }
  }

  Future<RefundRequest> cancel(String referenceId) async {
    try {
      final response = await _apiClient.raw.post<Map<String, dynamic>>(
        '/refund-requests/$referenceId/cancel',
      );
      return RefundRequest.fromJson(response.data!);
    } on DioException catch (error) {
      throw _classify(error);
    }
  }

  PaymentFailure _classify(DioException error) {
    final statusCode = error.response?.statusCode;
    final backendMessage = extractBackendMessage(error);
    if (statusCode == 409) return PaymentConflictFailure(backendMessage);
    if (statusCode != null && statusCode >= 400 && statusCode < 500) {
      return PaymentValidationFailure(backendMessage);
    }
    return const PaymentServiceUnavailableFailure();
  }
}
