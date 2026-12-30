import 'package:dio/dio.dart';

import '../../../core/api_client/api_client.dart';
import '../models/auth_session.dart';
import '../models/session_failure.dart';

/// `/auth/sessions` — sesiones activas de la cuenta. Todo el árbol usa el Bearer del usuario
/// (ver `BearerAuthInterceptor`), sin Basic Auth de cliente.
class SessionsRepository {
  SessionsRepository(this._apiClient);

  final ApiClient _apiClient;

  /// `GET /auth/sessions`, ya ordenadas por el backend (última actividad primero).
  Future<List<AuthSession>> fetchSessions() async {
    try {
      final response = await _apiClient.raw.get<List<dynamic>>(
        '/auth/sessions',
      );
      return (response.data ?? [])
          .map((json) => AuthSession.fromJson(json as Map<String, dynamic>))
          .toList();
    } on DioException catch (error) {
      throw _classify(error);
    }
  }

  /// `DELETE /auth/sessions/:id` — el otro dispositivo conserva su access token unos minutos.
  Future<void> revokeSession(String id) async {
    try {
      await _apiClient.raw.delete<dynamic>(
        '/auth/sessions/${Uri.encodeComponent(id)}',
      );
    } on DioException catch (error) {
      if (error.response?.statusCode == 404) {
        throw const SessionNotFoundFailure();
      }
      throw _classify(error);
    }
  }

  /// `POST /auth/sessions/revoke-others`. Devuelve cuántas sesiones se cerraron.
  Future<int> revokeOtherSessions() async {
    try {
      final response = await _apiClient.raw.post<Map<String, dynamic>>(
        '/auth/sessions/revoke-others',
      );
      return response.data!['revoked'] as int;
    } on DioException catch (error) {
      if (error.response?.statusCode == 409 &&
          _errorCode(error) == 'CURRENT_SESSION_UNKNOWN') {
        throw const CurrentSessionUnknownFailure();
      }
      throw _classify(error);
    }
  }

  SessionFailure _classify(DioException error) {
    return error.response == null
        ? const SessionNoConnectionFailure()
        : const SessionServiceFailure();
  }

  /// El envelope de error llega sin desenvolver: `{success:false, error:{code, errorCode?, ...}}`.
  Object? _errorCode(DioException error) {
    final data = error.response?.data;
    final field = data is Map ? data['error'] : null;
    if (field is! Map) return null;
    return field['errorCode'] ?? field['code'];
  }
}
