// Suite: repositorio de la verificación en dos pasos
// Casos: CP-MOB-AUTH-045..047 (ver test/qa/casos/CP-AUTH.md)
// Tipo: unitaria   Prioridad: P1
// Precondiciones: Dio y AuthRepository mockeados
// Trazabilidad: AUTH-1 MFA TOTP; specs/auth-and-session.md
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';
import 'package:tekoapp_mobile/features/auth/data/auth_repository.dart';
import 'package:tekoapp_mobile/features/auth/data/mfa_repository.dart';
import 'package:tekoapp_mobile/features/auth/models/mfa_failure.dart';

class _MockDio extends Mock implements Dio {}

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _MockDio dio;
  late _MockAuthRepository auth;
  late MfaRepository repository;

  setUp(() {
    dio = _MockDio();
    auth = _MockAuthRepository();
    when(() => dio.interceptors).thenReturn(Interceptors());
    when(() => auth.encryptPassword('secreta'))
        .thenAnswer((_) async => 'cifrada');
    repository = MfaRepository(ApiClient(dio: dio), auth);
  });

  Response<T> response<T>(T data) =>
      Response<T>(requestOptions: RequestOptions(), data: data);

  DioException httpError(
    int status, {
    Map<String, dynamic>? error,
    String? retryAfter,
  }) {
    final options = RequestOptions();
    return DioException(
      requestOptions: options,
      response: Response<dynamic>(
        requestOptions: options,
        statusCode: status,
        headers: Headers.fromMap({
          if (retryAfter != null) 'retry-after': [retryAfter],
        }),
        data: {'success': false, 'error': error},
      ),
    );
  }

  void stubPost(String path, Map<String, dynamic> data) {
    when(
      () => dio.post<Map<String, dynamic>>(path, data: any(named: 'data')),
    ).thenAnswer((_) async => response<Map<String, dynamic>>(data));
  }

  Object? bodySentTo(String path) => verify(
        () => dio.post<Map<String, dynamic>>(
          path,
          data: captureAny(named: 'data'),
        ),
      ).captured.single;

  test('lee el estado con y sin fecha de activación', () async {
    when(() => dio.get<Map<String, dynamic>>('/auth/mfa')).thenAnswer(
      (_) async => response<Map<String, dynamic>>({
        'enabled': true,
        'enabledAt': '2026-12-30T10:00:00.000Z',
        'recoveryCodesRemaining': 7,
      }),
    );
    final enabled = await repository.fetchStatus();
    expect(enabled.enabledAt, DateTime.utc(2026, 12, 30, 10));
    expect(enabled.recoveryCodesRemaining, 7);

    when(() => dio.get<Map<String, dynamic>>('/auth/mfa')).thenAnswer(
      (_) async => response<Map<String, dynamic>>({
        'enabled': false,
        'enabledAt': null,
        'recoveryCodesRemaining': 0,
      }),
    );
    final disabled = await repository.fetchStatus();
    expect(disabled.enabled, isFalse);
    expect(disabled.enabledAt, isNull);
  });

  test('el alta manda la contraseña cifrada y devuelve el secreto', () async {
    stubPost('/auth/mfa/enroll', {
      'secret': 'ABC',
      'otpauthUri': 'otpauth://totp/x?secret=ABC',
    });

    final enrollment = await repository.enroll(password: 'secreta');

    expect(enrollment.secret, 'ABC');
    expect(bodySentTo('/auth/mfa/enroll'), {'password': 'cifrada'});
  });

  test('confirmar y regenerar devuelven los códigos de recuperación', () async {
    for (final path in [
      '/auth/mfa/enroll/confirm',
      '/auth/mfa/recovery-codes',
    ]) {
      stubPost(path, {
        'recoveryCodes': ['a', 'b'],
      });
    }

    expect(await repository.confirm(code: '111111'), ['a', 'b']);
    expect(
      await repository.regenerateRecoveryCodes(code: '222222'),
      ['a', 'b'],
    );
    expect(bodySentTo('/auth/mfa/enroll/confirm'), {'code': '111111'});
    expect(bodySentTo('/auth/mfa/recovery-codes'), {'code': '222222'});
  });

  test('desactivar manda la contraseña cifrada y un solo segundo factor',
      () async {
    when(
      () => dio.post<dynamic>('/auth/mfa/disable', data: any(named: 'data')),
    ).thenAnswer((_) async => response<dynamic>(null));

    await repository.disable(password: 'secreta', code: '123456');
    await repository.disable(password: 'secreta', recoveryCode: 'abcde-fgh23');

    final sent = verify(
      () => dio.post<dynamic>(
        '/auth/mfa/disable',
        data: captureAny(named: 'data'),
      ),
    ).captured;
    expect(sent, [
      {'password': 'cifrada', 'code': '123456'},
      {'password': 'cifrada', 'recoveryCode': 'abcde-fgh23'},
    ]);
  });

  final errors = <(int, String, Matcher)>[
    (400, 'MFA_INVALID_CREDENTIALS', isA<MfaInvalidCredentialsFailure>()),
    (400, 'MFA_INVALID_CODE', isA<MfaWrongCodeFailure>()),
    (409, 'MFA_ALREADY_ENABLED', isA<MfaAlreadyEnabledFailure>()),
    (409, 'MFA_NOT_PENDING', isA<MfaNotPendingFailure>()),
    (409, 'MFA_NOT_ENABLED', isA<MfaNotEnabledFailure>()),
    (503, 'MFA_UNAVAILABLE', isA<MfaUnavailableFailure>()),
    (500, 'OTHER', isA<MfaServiceFailure>()),
  ];
  for (final (status, code, matcher) in errors) {
    test('un $status $code se clasifica', () async {
      when(() => dio.get<Map<String, dynamic>>('/auth/mfa'))
          .thenThrow(httpError(status, error: {'errorCode': code}));

      await expectLater(repository.fetchStatus(), throwsA(matcher));
    });
  }

  test('un 429 toma la espera de details o del header Retry-After', () async {
    for (final error in [
      httpError(
        429,
        error: {
          'errorCode': 'MFA_TOO_MANY_ATTEMPTS',
          'details': {'retryAfter': 61},
        },
      ),
      httpError(429, retryAfter: '61'),
    ]) {
      when(() => dio.get<Map<String, dynamic>>('/auth/mfa')).thenThrow(error);

      await expectLater(
        repository.fetchStatus(),
        throwsA(
          isA<MfaTooManyAttemptsFailure>()
              .having((f) => f.retryAfterMinutes, 'minutos', 2),
        ),
      );
    }
  });

  test('sin respuesta del servidor es un problema de conexión', () async {
    when(() => dio.get<Map<String, dynamic>>('/auth/mfa'))
        .thenThrow(DioException(requestOptions: RequestOptions()));

    await expectLater(
      repository.fetchStatus(),
      throwsA(isA<MfaNoConnectionFailure>()),
    );
  });
}
