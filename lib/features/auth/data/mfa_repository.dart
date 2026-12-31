import 'package:dio/dio.dart';

import '../../../core/api_client/api_client.dart';
import '../models/mfa_failure.dart';
import '../models/mfa_status.dart';
import 'auth_repository.dart';

/// `/auth/mfa` — verificación en dos pasos de la propia cuenta, con el Bearer del usuario. La
/// contraseña viaja cifrada igual que en el login (ver [AuthRepository.encryptPassword]).
class MfaRepository {
  MfaRepository(this._apiClient, this._authRepository);

  final ApiClient _apiClient;
  final AuthRepository _authRepository;

  Future<MfaStatus> fetchStatus() => _guard(() async {
        final response = await _apiClient.raw.get<Map<String, dynamic>>(
          '/auth/mfa',
        );
        return MfaStatus.fromJson(response.data!);
      });

  Future<MfaEnrollment> enroll({required String password}) => _guard(() async {
        final response = await _apiClient.raw.post<Map<String, dynamic>>(
          '/auth/mfa/enroll',
          data: {
            'password': await _authRepository.encryptPassword(password),
          },
        );
        return MfaEnrollment.fromJson(response.data!);
      });

  /// Activa el MFA y devuelve los códigos de recuperación, que solo llegan en esta respuesta.
  Future<List<String>> confirm({required String code}) => _guard(() async {
        final response = await _apiClient.raw.post<Map<String, dynamic>>(
          '/auth/mfa/enroll/confirm',
          data: {'code': code},
        );
        return _recoveryCodes(response.data!);
      });

  /// Se manda exactamente uno entre [code] y [recoveryCode].
  Future<void> disable({
    required String password,
    String? code,
    String? recoveryCode,
  }) {
    assert((code == null) != (recoveryCode == null));
    return _guard(() async {
      await _apiClient.raw.post<dynamic>(
        '/auth/mfa/disable',
        data: {
          'password': await _authRepository.encryptPassword(password),
          if (code != null) 'code': code,
          if (recoveryCode != null) 'recoveryCode': recoveryCode,
        },
      );
    });
  }

  /// Los códigos anteriores dejan de servir.
  Future<List<String>> regenerateRecoveryCodes({required String code}) =>
      _guard(() async {
        final response = await _apiClient.raw.post<Map<String, dynamic>>(
          '/auth/mfa/recovery-codes',
          data: {'code': code},
        );
        return _recoveryCodes(response.data!);
      });

  List<String> _recoveryCodes(Map<String, dynamic> data) =>
      (data['recoveryCodes'] as List<dynamic>).cast<String>();

  Future<T> _guard<T>(Future<T> Function() request) async {
    try {
      return await request();
    } on DioException catch (error) {
      throw _classify(error);
    }
  }

  MfaFailure _classify(DioException error) {
    final response = error.response;
    if (response == null) return const MfaNoConnectionFailure();

    final data = response.data;
    final body = data is Map ? data['error'] : null;
    final map = body is Map ? body : const <Object?, Object?>{};
    switch (map['errorCode']) {
      case 'MFA_INVALID_CREDENTIALS':
        return const MfaInvalidCredentialsFailure();
      case 'MFA_INVALID_CODE':
        return const MfaWrongCodeFailure();
      case 'MFA_ALREADY_ENABLED':
        return const MfaAlreadyEnabledFailure();
      case 'MFA_NOT_PENDING':
        return const MfaNotPendingFailure();
      case 'MFA_NOT_ENABLED':
        return const MfaNotEnabledFailure();
      case 'MFA_UNAVAILABLE':
        return const MfaUnavailableFailure();
    }
    if (response.statusCode == 429) {
      final details = map['details'];
      final seconds = int.tryParse(
        '${(details is Map ? details['retryAfter'] : null) ?? map['retryAfter'] ?? response.headers.value('retry-after')}',
      );
      return MfaTooManyAttemptsFailure(
        retryAfter:
            seconds == null || seconds < 0 ? null : Duration(seconds: seconds),
      );
    }
    return const MfaServiceFailure();
  }
}
