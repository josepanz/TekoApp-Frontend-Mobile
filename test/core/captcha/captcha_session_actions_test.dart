// Captcha en pago y alta de solicitudes (acciones con sesión).
// Casos: CP-MOB-PAY-CAP-001..004 (ver test/qa/casos/CP-PAY.md)
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';
import 'package:tekoapp_mobile/core/captcha/captcha_config.dart';
import 'package:tekoapp_mobile/features/services/data/services_repository.dart';
import 'package:tekoapp_mobile/features/services/models/service_failure.dart';

class _MockDio extends Mock implements Dio {}

CaptchaConfig _config(Map<String, Object?> actionModes) =>
    CaptchaConfig.fromJson({
      'mode': 'off',
      'siteKey': 'sk_test',
      'issuer': 'https://guardian.test',
      'actionModes': actionModes,
    });

void main() {
  group('CaptchaConfig con acciones con sesión', () {
    test('CP-MOB-PAY-CAP-001 cada acción usa su modo', () {
      final config = _config({'payment': 'enforce', 'service_create': 'off'});

      expect(config.challengeFor(CaptchaAction.payment), 'payment');
      expect(config.challengeFor(CaptchaAction.serviceCreate), isNull);
      expect(config.challengeFor(CaptchaAction.login), isNull);
    });

    test('CP-MOB-PAY-CAP-002 el alta de servicio viaja como service_create',
        () {
      final config = _config({'service_create': 'shadow'});

      expect(
        config.challengeFor(CaptchaAction.serviceCreate),
        'service_create',
      );
    });

    test('CP-MOB-PAY-CAP-003 sin actionModes no se pide captcha', () {
      final config = CaptchaConfig.fromJson({
        'mode': 'enforce',
        'siteKey': 'sk_test',
        'issuer': 'https://guardian.test',
      });

      expect(config.challengeFor(CaptchaAction.payment), isNull);
      expect(config.challengeFor(CaptchaAction.login), 'login');
    });
  });

  test('CP-MOB-PAY-CAP-004 el rechazo del captcha y el 429 se distinguen',
      () async {
    final dio = _MockDio();
    when(() => dio.interceptors).thenReturn(Interceptors());
    final repository = ServicesRepository(ApiClient(dio: dio));
    DioException failure(int status, [String? errorCode]) {
      final request = RequestOptions(path: '/services');
      return DioException(
        requestOptions: request,
        response: Response(
          requestOptions: request,
          statusCode: status,
          data: {
            'error': {'errorCode': errorCode},
          },
        ),
      );
    }

    for (final (error, matcher) in [
      (failure(403, 'CAPTCHA_REQUIRED'), isA<ServiceCaptchaRequiredFailure>()),
      (
        failure(503, 'CAPTCHA_UNAVAILABLE'),
        isA<ServiceCaptchaUnavailableFailure>()
      ),
      (failure(429), isA<ServiceRateLimitedFailure>()),
    ]) {
      when(
        () => dio.post<Map<String, dynamic>>(
          '/services',
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenThrow(error);

      await expectLater(
        repository.createService(
          title: 't',
          description: 'd',
          categoryId: 1,
          serviceTypeId: 1,
          latitude: 0,
          longitude: 0,
          address: 'a',
          captchaToken: 'token-1',
        ),
        throwsA(matcher),
      );
    }
  });
}
