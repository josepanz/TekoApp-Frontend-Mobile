// Suite: login en dos pasos en el repositorio de auth
// Casos: CP-MOB-AUTH-041..044 (ver test/qa/casos/CP-AUTH.md)
// Tipo: unitaria   Prioridad: P0
// Precondiciones: Dio y secure storage mockeados; par RSA generado en el test
// Trazabilidad: AUTH-1 MFA TOTP; specs/auth-and-session.md
import 'package:basic_utils/basic_utils.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';
import 'package:tekoapp_mobile/core/auth/token_storage_keys.dart';
import 'package:tekoapp_mobile/features/auth/data/auth_repository.dart';
import 'package:tekoapp_mobile/features/auth/models/login_failure.dart';

class _MockDio extends Mock implements Dio {}

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

void main() {
  late _MockDio dio;
  late _MockSecureStorage secureStorage;
  late AuthRepository repository;
  late String publicKeyPem;

  setUpAll(() {
    registerFallbackValue(Options());
    final keyPair = CryptoUtils.generateRSAKeyPair(keySize: 2048);
    publicKeyPem = CryptoUtils.encodeRSAPublicKeyToPem(
      keyPair.publicKey as RSAPublicKey,
    );
  });

  Response<Map<String, dynamic>> ok(String path, Map<String, dynamic> data) =>
      Response(requestOptions: RequestOptions(path: path), data: data);

  DioException rejected(int status, String? errorCode) {
    final options = RequestOptions(path: '/auth/login/mfa');
    return DioException(
      requestOptions: options,
      response: Response(
        requestOptions: options,
        statusCode: status,
        data: {
          'error': {'errorCode': errorCode},
        },
      ),
    );
  }

  setUp(() {
    dio = _MockDio();
    secureStorage = _MockSecureStorage();
    when(() => dio.interceptors).thenReturn(Interceptors());
    when(
      () => secureStorage.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenAnswer((_) async {});
    repository = AuthRepository(
      ApiClient(dio: dio),
      secureStorage: secureStorage,
    );
    when(
      () => dio.get<Map<String, dynamic>>(
        '/auth/public-key',
        options: any(named: 'options'),
      ),
    ).thenAnswer(
      (_) async => ok('/auth/public-key', {'publicKeyPem': publicKeyPem}),
    );
    when(
      () => dio.post<Map<String, dynamic>>(
        '/auth/nonce',
        options: any(named: 'options'),
      ),
    ).thenAnswer((_) async => ok('/auth/nonce', {'nonce': 'n'}));
  });

  void stubMfa({Map<String, dynamic>? data, DioException? error}) {
    final stub = when(
      () => dio.post<Map<String, dynamic>>(
        '/auth/login/mfa',
        data: any(named: 'data'),
        options: any(named: 'options'),
      ),
    );
    if (error != null) {
      stub.thenThrow(error);
    } else {
      stub.thenAnswer((_) async => ok('/auth/login/mfa', data!));
    }
  }

  List<dynamic> sentToMfa() => verify(
        () => dio.post<Map<String, dynamic>>(
          '/auth/login/mfa',
          data: captureAny(named: 'data'),
          options: captureAny(named: 'options'),
        ),
      ).captured;

  test('con MFA el login devuelve el desafío y no guarda ningún token',
      () async {
    // Arrange
    when(
      () => dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: any(named: 'data'),
        options: any(named: 'options'),
      ),
    ).thenAnswer(
      (_) async => ok('/auth/login', {'mfaRequired': true, 'mfaToken': 'tk'}),
    );

    // Act
    final result = await repository.login(email: 'a@b.com', password: 'x');

    // Assert
    expect(result.mfaToken, 'tk');
    expect(result.success, isFalse);
    verifyNever(
      () => secureStorage.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    );
  });

  test('el código se envía con Basic Auth de cliente y abre la sesión',
      () async {
    // Arrange
    stubMfa(data: {'login': true, 'accessToken': 'at'});

    // Act
    final result =
        await repository.loginWithMfa(mfaToken: 'tk', code: '123456');

    // Assert
    expect(result.success, isTrue);
    final sent = sentToMfa();
    expect(sent[0], {'mfaToken': 'tk', 'code': '123456'});
    expect(
      (sent[1] as Options).headers!['Authorization'],
      startsWith('Basic '),
    );
    verify(
      () => secureStorage.write(
        key: TokenStorageKeys.accessToken,
        value: 'at',
      ),
    ).called(1);
  });

  test('con un código de recuperación no se manda `code`', () async {
    // Arrange
    stubMfa(data: {'login': true, 'accessToken': 'at'});

    // Act
    await repository.loginWithMfa(mfaToken: 'tk', recoveryCode: 'abcde-fgh23');

    // Assert
    expect(
      sentToMfa()[0],
      {'mfaToken': 'tk', 'recoveryCode': 'abcde-fgh23'},
    );
  });

  final errors = <(int, String?, Matcher)>[
    (401, 'MFA_INVALID_CODE', isA<MfaInvalidCodeFailure>()),
    (401, 'MFA_CHALLENGE_EXPIRED', isA<MfaChallengeExpiredFailure>()),
    (429, 'ACCOUNT_TEMPORARILY_LOCKED', isA<AccountLockedFailure>()),
    (429, null, isA<RateLimitedFailure>()),
    (401, 'USER_BLOCKED', isA<AccountBlockedFailure>()),
    (503, 'MFA_UNAVAILABLE', isA<ServiceUnavailableFailure>()),
  ];
  for (final (status, code, matcher) in errors) {
    test('un $status $code se clasifica para la pantalla', () async {
      stubMfa(error: rejected(status, code));

      await expectLater(
        repository.loginWithMfa(mfaToken: 'tk', code: '123456'),
        throwsA(matcher),
      );
    });
  }

  test('sin respuesta del servidor es un problema de conexión', () async {
    stubMfa(error: DioException(requestOptions: RequestOptions()));

    await expectLater(
      repository.loginWithMfa(mfaToken: 'tk', code: '123456'),
      throwsA(isA<NoConnectionFailure>()),
    );
  });
}
