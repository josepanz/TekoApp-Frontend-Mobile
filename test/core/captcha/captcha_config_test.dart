// Suite: configuración del captcha y su lectura del backend
// Casos: CP-MOB-AUTH-031 (ver test/qa/casos/CP-AUTH.md)
// Tipo: unitaria   Prioridad: P0
// Precondiciones: Dio mockeado
// Trazabilidad: AUTH-1 captcha; openspec/specs/auth-and-session.md
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';
import 'package:tekoapp_mobile/core/captcha/captcha_config.dart';
import 'package:tekoapp_mobile/core/captcha/captcha_config_repository.dart';

class _MockDio extends Mock implements Dio {}

void main() {
  Map<String, Object?> json({
    String mode = 'enforce',
    Object? issuer = 'https://guardian.test/',
    Object? actions,
  }) =>
      {
        'mode': mode,
        'siteKey': 'sk_test',
        'issuer': issuer,
        'actions': actions,
      };

  test('off no pide desafío', () {
    final config = CaptchaConfig.fromJson(json(mode: 'off'));

    expect(config.challengeFor(CaptchaAction.login), isNull);
  });

  test('shadow y enforce piden la acción del flujo y normalizan el issuer', () {
    for (final mode in ['shadow', 'enforce']) {
      final config = CaptchaConfig.fromJson(json(mode: mode));

      expect(config.issuer, 'https://guardian.test');
      expect(config.challengeFor(CaptchaAction.register), 'register');
    }
  });

  test('respeta el nombre de acción publicado y el flujo desactivado', () {
    final config = CaptchaConfig.fromJson(
      json(actions: {'login': 'signin', 'register': false, 'reset': 'NO VALE'}),
    );

    expect(config.challengeFor(CaptchaAction.login), 'signin');
    expect(config.challengeFor(CaptchaAction.register), isNull);
    expect(config.challengeFor(CaptchaAction.reset), 'reset');
  });

  test('descarta respuestas inesperadas e issuers sin https', () {
    for (final value in <Object?>[
      null,
      'texto',
      {'mode': 'otro'},
      json(issuer: 'http://guardian.test'),
      json(issuer: 'javascript:alert(1)'),
      json(issuer: null),
    ]) {
      expect(
        CaptchaConfig.fromJson(value).challengeFor(CaptchaAction.login),
        isNull,
        reason: '$value',
      );
    }
  });

  group('CaptchaConfigRepository', () {
    late _MockDio dio;
    late CaptchaConfigRepository repository;

    setUp(() {
      dio = _MockDio();
      when(() => dio.interceptors).thenReturn(Interceptors());
      repository = CaptchaConfigRepository(ApiClient(dio: dio));
    });

    test('lee la configuración', () async {
      when(
        () => dio.get<dynamic>(
          '/auth/captcha-config',
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: '/auth/captcha-config'),
          data: json(),
        ),
      );

      final config = await repository.fetch();

      expect(config.mode, CaptchaMode.enforce);
      expect(config.siteKey, 'sk_test');
    });

    test('si no se puede leer, queda en off', () async {
      when(
        () => dio.get<dynamic>(
          '/auth/captcha-config',
          options: any(named: 'options'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/auth/captcha-config'),
        ),
      );

      expect((await repository.fetch()).mode, CaptchaMode.off);
    });
  });
}
