import 'package:basic_utils/basic_utils.dart';
import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';
import 'package:tekoapp_mobile/core/auth/token_storage_keys.dart';
import 'package:tekoapp_mobile/features/auth/data/auth_repository.dart';
import 'package:tekoapp_mobile/features/auth/models/login_failure.dart';
import 'package:tekoapp_mobile/features/auth/models/register_failure.dart';
import 'package:tekoapp_mobile/features/auth/models/scope_failure.dart';

class _MockDio extends Mock implements Dio {}

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

class _MockCookieJar extends Mock implements CookieJar {}

void main() {
  late _MockDio dio;
  late _MockSecureStorage secureStorage;
  late _MockCookieJar cookieJar;
  late AuthRepository repository;
  late String testPublicKeyPem;

  setUpAll(() {
    registerFallbackValue(Options());
    final keyPair = CryptoUtils.generateRSAKeyPair(keySize: 2048);
    testPublicKeyPem = CryptoUtils.encodeRSAPublicKeyToPem(
      keyPair.publicKey as RSAPublicKey,
    );
  });

  setUp(() {
    dio = _MockDio();
    secureStorage = _MockSecureStorage();
    cookieJar = _MockCookieJar();
    when(() => dio.interceptors).thenReturn(Interceptors());
    repository = AuthRepository(
      ApiClient(dio: dio),
      secureStorage: secureStorage,
      cookieJar: cookieJar,
    );
  });

  Response<Map<String, dynamic>> jsonResponse(
    String path,
    Map<String, dynamic> data,
  ) {
    return Response(requestOptions: RequestOptions(path: path), data: data);
  }

  group('fetchPublicKeyPem', () {
    test('devuelve la clave pública del backend', () async {
      // Arrange
      when(
        () => dio.get<Map<String, dynamic>>(
          '/auth/public-key',
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => jsonResponse('/auth/public-key', {
          'publicKeyPem': testPublicKeyPem,
        }),
      );

      // Act
      final result = await repository.fetchPublicKeyPem();

      // Assert
      expect(result, testPublicKeyPem);
    });
  });

  group('fetchNonce', () {
    test('devuelve el nonce del backend', () async {
      // Arrange
      when(
        () => dio.post<Map<String, dynamic>>(
          '/auth/nonce',
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => jsonResponse('/auth/nonce', {'nonce': 'nonce-abc'}),
      );

      // Act
      final result = await repository.fetchNonce();

      // Assert
      expect(result, 'nonce-abc');
    });
  });

  group('login', () {
    void mockPreLoginCalls() {
      when(
        () => dio.get<Map<String, dynamic>>(
          '/auth/public-key',
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => jsonResponse('/auth/public-key', {
          'publicKeyPem': testPublicKeyPem,
        }),
      );
      when(
        () => dio.post<Map<String, dynamic>>(
          '/auth/nonce',
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => jsonResponse('/auth/nonce', {'nonce': 'nonce-abc'}),
      );
    }

    test(
      'persiste el accessToken y retorna éxito cuando las credenciales son válidas',
      () async {
        // Arrange
        mockPreLoginCalls();
        when(
          () => dio.post<Map<String, dynamic>>(
            '/auth/login',
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        ).thenAnswer(
          (_) async => jsonResponse('/auth/login', {
            'login': true,
            'requiredNewPassword': false,
            'accessToken': 'access-token-123',
          }),
        );
        when(
          () => secureStorage.write(
            key: any(named: 'key'),
            value: any(named: 'value'),
          ),
        ).thenAnswer((_) async {});

        // Act
        final result = await repository.login(
          email: 'user@test.com',
          password: 'S3cr3t!',
        );

        // Assert
        expect(result.success, isTrue);
        expect(result.requiresNewPassword, isFalse);
        expect(result.accessToken, 'access-token-123');
        verify(
          () => secureStorage.write(
            key: AuthRepository.accessTokenStorageKey,
            value: 'access-token-123',
          ),
        ).called(1);
      },
    );

    test(
      'lanza InvalidCredentialsFailure cuando el backend responde 401',
      () async {
        // Arrange
        mockPreLoginCalls();
        when(
          () => dio.post<Map<String, dynamic>>(
            '/auth/login',
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        ).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/auth/login'),
            response: Response(
              requestOptions: RequestOptions(path: '/auth/login'),
              statusCode: 401,
            ),
          ),
        );

        // Act & Assert
        await expectLater(
          repository.login(email: 'user@test.com', password: 'bad-pass'),
          throwsA(isA<InvalidCredentialsFailure>()),
        );
      },
    );

    void stubLoginError({
      required int status,
      Object? data,
      Map<String, List<String>> headers = const {},
    }) {
      mockPreLoginCalls();
      when(
        () => dio.post<Map<String, dynamic>>(
          '/auth/login',
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/auth/login'),
          response: Response(
            requestOptions: RequestOptions(path: '/auth/login'),
            statusCode: status,
            data: data,
            headers: Headers.fromMap(headers),
          ),
        ),
      );
    }

    test(
      'lanza AccountLockedFailure con retryAfter cuando el 429 trae ACCOUNT_TEMPORARILY_LOCKED',
      () async {
        // Arrange
        stubLoginError(
          status: 429,
          data: {
            'success': false,
            'error': {
              'code': 429,
              'errorCode': 'ACCOUNT_TEMPORARILY_LOCKED',
              'retryAfter': 300,
              'details': {
                'retryAfter': 300,
                'lockedUntil': '2026-12-20T10:05:00.000Z',
              },
            },
          },
          headers: {
            'retry-after': ['300'],
          },
        );

        // Act & Assert
        await expectLater(
          repository.login(email: 'user@test.com', password: 'x'),
          throwsA(
            isA<AccountLockedFailure>()
                .having(
                  (f) => f.retryAfter,
                  'retryAfter',
                  const Duration(minutes: 5),
                )
                .having((f) => f.retryAfterMinutes, 'minutos', 5)
                .having(
                  (f) => f.lockedUntil,
                  'lockedUntil',
                  DateTime.utc(2026, 12, 20, 10, 5),
                ),
          ),
        );
      },
    );

    test(
      'un 429 sin errorCode es RateLimitedFailure con el header Retry-After, no bloqueo de cuenta',
      () async {
        // Arrange
        stubLoginError(
          status: 429,
          data: {
            'error': {'message': 'Too Many Requests'},
          },
          headers: {
            'retry-after': ['61'],
          },
        );

        // Act & Assert
        await expectLater(
          repository.login(email: 'user@test.com', password: 'x'),
          throwsA(
            isA<RateLimitedFailure>()
                .having(
                  (f) => f.retryAfter,
                  'retryAfter',
                  const Duration(seconds: 61),
                )
                .having((f) => f.retryAfterSeconds, 'segundos', 61),
          ),
        );
      },
    );

    test(
      'un 429 sin ningún dato es RateLimitedFailure sin tiempo informado',
      () async {
        // Arrange
        stubLoginError(status: 429);

        // Act & Assert
        await expectLater(
          repository.login(email: 'user@test.com', password: 'x'),
          throwsA(
            isA<RateLimitedFailure>().having(
              (f) => f.retryAfterSeconds,
              'segundos',
              isNull,
            ),
          ),
        );
      },
    );

    test(
      'un 429 con otro errorCode (no el de bloqueo de cuenta) tampoco es AccountLockedFailure',
      () async {
        // Arrange
        stubLoginError(
          status: 429,
          data: {
            'error': {
              'errorCode': 'THROTTLED',
              'message': 'ThrottlerException',
            },
          },
        );

        // Act & Assert
        await expectLater(
          repository.login(email: 'user@test.com', password: 'x'),
          throwsA(isA<RateLimitedFailure>()),
        );
      },
    );

    test(
      'lanza AccountBlockedFailure cuando el 401 trae USER_BLOCKED',
      () async {
        // Arrange
        stubLoginError(
          status: 401,
          data: {
            'error': {'errorCode': 'USER_BLOCKED'},
          },
        );

        // Act & Assert
        await expectLater(
          repository.login(email: 'user@test.com', password: 'x'),
          throwsA(isA<AccountBlockedFailure>()),
        );
      },
    );

    test(
      'un 401 con otro errorCode sigue siendo InvalidCredentialsFailure',
      () async {
        // Arrange
        stubLoginError(
          status: 401,
          data: {
            'error': {'errorCode': 'OTHER', 'message': 'Unauthorized'},
          },
        );

        // Act & Assert
        await expectLater(
          repository.login(email: 'user@test.com', password: 'x'),
          throwsA(isA<InvalidCredentialsFailure>()),
        );
      },
    );

    test(
      'lanza ServiceUnavailableFailure cuando el backend responde 5xx',
      () async {
        // Arrange
        mockPreLoginCalls();
        when(
          () => dio.post<Map<String, dynamic>>(
            '/auth/login',
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        ).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/auth/login'),
            response: Response(
              requestOptions: RequestOptions(path: '/auth/login'),
              statusCode: 503,
            ),
          ),
        );

        // Act & Assert
        await expectLater(
          repository.login(email: 'user@test.com', password: 'pass'),
          throwsA(isA<ServiceUnavailableFailure>()),
        );
      },
    );

    test(
      'lanza NoConnectionFailure cuando no hay respuesta del servidor',
      () async {
        // Arrange
        mockPreLoginCalls();
        when(
          () => dio.post<Map<String, dynamic>>(
            '/auth/login',
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        ).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/auth/login'),
            type: DioExceptionType.connectionError,
          ),
        );

        // Act & Assert
        await expectLater(
          repository.login(email: 'user@test.com', password: 'pass'),
          throwsA(isA<NoConnectionFailure>()),
        );
      },
    );
  });

  group('register', () {
    void mockPublicKeyCall() {
      when(
        () => dio.get<Map<String, dynamic>>(
          '/auth/public-key',
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => jsonResponse('/auth/public-key', {
          'publicKeyPem': testPublicKeyPem,
        }),
      );
    }

    test('devuelve el resultado cuando el registro es exitoso', () async {
      // Arrange
      mockPublicKeyCall();
      when(
        () => dio.post<Map<String, dynamic>>(
          '/onboarding',
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => jsonResponse('/onboarding', {
          'referenceId': 'ref-uuid-1',
          'email': 'ana@test.com',
          'status': 'PENDING_VERIFICATION',
        }),
      );

      // Act
      final result = await repository.register(
        firstName: 'Ana',
        lastName: 'García',
        email: 'ana@test.com',
        phoneNumber: '0981234567',
        password: 'S3cr3t!Pass',
        confirmPassword: 'S3cr3t!Pass',
        acceptTerms: true,
      );

      // Assert
      expect(result.referenceId, 'ref-uuid-1');
      expect(result.email, 'ana@test.com');
      expect(result.status, 'PENDING_VERIFICATION');
    });

    test(
      'lanza EmailAlreadyRegisteredFailure cuando el backend responde 409',
      () async {
        // Arrange
        mockPublicKeyCall();
        when(
          () => dio.post<Map<String, dynamic>>(
            '/onboarding',
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        ).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/onboarding'),
            response: Response(
              requestOptions: RequestOptions(path: '/onboarding'),
              statusCode: 409,
            ),
          ),
        );

        // Act & Assert
        await expectLater(
          repository.register(
            firstName: 'Ana',
            lastName: 'García',
            email: 'ana@test.com',
            phoneNumber: '0981234567',
            password: 'S3cr3t!Pass',
            confirmPassword: 'S3cr3t!Pass',
            acceptTerms: true,
          ),
          throwsA(isA<EmailAlreadyRegisteredFailure>()),
        );
      },
    );

    test(
      'lanza RegisterServiceUnavailableFailure cuando el backend responde 5xx',
      () async {
        // Arrange
        mockPublicKeyCall();
        when(
          () => dio.post<Map<String, dynamic>>(
            '/onboarding',
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        ).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/onboarding'),
            response: Response(
              requestOptions: RequestOptions(path: '/onboarding'),
              statusCode: 503,
            ),
          ),
        );

        // Act & Assert
        await expectLater(
          repository.register(
            firstName: 'Ana',
            lastName: 'García',
            email: 'ana@test.com',
            phoneNumber: '0981234567',
            password: 'S3cr3t!Pass',
            confirmPassword: 'S3cr3t!Pass',
            acceptTerms: true,
          ),
          throwsA(isA<RegisterServiceUnavailableFailure>()),
        );
      },
    );

    test(
      'lanza RegisterNoConnectionFailure cuando no hay respuesta del servidor',
      () async {
        // Arrange
        mockPublicKeyCall();
        when(
          () => dio.post<Map<String, dynamic>>(
            '/onboarding',
            data: any(named: 'data'),
            options: any(named: 'options'),
          ),
        ).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/onboarding'),
            type: DioExceptionType.connectionError,
          ),
        );

        // Act & Assert
        await expectLater(
          repository.register(
            firstName: 'Ana',
            lastName: 'García',
            email: 'ana@test.com',
            phoneNumber: '0981234567',
            password: 'S3cr3t!Pass',
            confirmPassword: 'S3cr3t!Pass',
            acceptTerms: true,
          ),
          throwsA(isA<RegisterNoConnectionFailure>()),
        );
      },
    );
  });

  group('revokeSession (CP-MOB-AUTH-009..010)', () {
    void stubLogout(Future<Response<dynamic>> Function(Invocation) answer) {
      when(
        () => dio.post<dynamic>(
          '/auth/logout',
          options: any(named: 'options'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).thenAnswer(answer);
    }

    Response<dynamic> noContent() => Response(
          requestOptions: RequestOptions(path: '/auth/logout'),
          statusCode: 204,
        );

    test('llama a POST /auth/logout con el Basic Auth del cliente', () async {
      // Arrange
      stubLogout((_) async => noContent());

      // Act
      await repository.revokeSession();

      // Assert
      final options = verify(
        () => dio.post<dynamic>(
          '/auth/logout',
          options: captureAny(named: 'options'),
          cancelToken: any(named: 'cancelToken'),
        ),
      ).captured.single as Options;
      expect(options.headers!['Authorization'], startsWith('Basic '));
    });

    for (final status in [null, 401, 500]) {
      test('no lanza si el backend falla (status $status)', () async {
        // Arrange
        final request = RequestOptions(path: '/auth/logout');
        stubLogout(
          (_) async => throw DioException(
            requestOptions: request,
            response: status == null
                ? null
                : Response(requestOptions: request, statusCode: status),
          ),
        );

        // Act + Assert
        await expectLater(repository.revokeSession(), completes);
      });
    }

    test('cancela el pedido si el backend no responde a tiempo', () async {
      // Arrange
      final slowRepository = AuthRepository(
        ApiClient(dio: dio),
        secureStorage: secureStorage,
        logoutTimeout: const Duration(milliseconds: 10),
      );
      stubLogout((invocation) async {
        final token = invocation.namedArguments[#cancelToken] as CancelToken;
        throw await token.whenCancel;
      });

      // Act + Assert
      await expectLater(slowRepository.revokeSession(), completes);
    });
  });

  group('readAccessToken / clearSession', () {
    test('lee el accessToken guardado', () async {
      // Arrange
      when(
        () => secureStorage.read(key: AuthRepository.accessTokenStorageKey),
      ).thenAnswer((_) async => 'stored-token');

      // Act
      final result = await repository.readAccessToken();

      // Assert
      expect(result, 'stored-token');
    });

    test('borra el accessToken guardado y la cookie del refreshToken',
        () async {
      // Arrange
      when(
        () => secureStorage.delete(key: AuthRepository.accessTokenStorageKey),
      ).thenAnswer((_) async {});
      when(() => cookieJar.deleteAll()).thenAnswer((_) async {});

      // Act
      await repository.clearSession();

      // Assert
      verify(
        () => secureStorage.delete(key: AuthRepository.accessTokenStorageKey),
      ).called(1);
      verify(() => cookieJar.deleteAll()).called(1);
    });
  });

  group('credenciales de login biométrico', () {
    test('guarda email y contraseña bajo sus claves propias', () async {
      // Arrange
      when(
        () => secureStorage.write(
          key: TokenStorageKeys.biometricEmail,
          value: any(named: 'value'),
        ),
      ).thenAnswer((_) async {});
      when(
        () => secureStorage.write(
          key: TokenStorageKeys.biometricPassword,
          value: any(named: 'value'),
        ),
      ).thenAnswer((_) async {});

      // Act
      await repository.saveBiometricCredentials(
        email: 'a@b.com',
        password: 'pass',
      );

      // Assert
      verify(
        () => secureStorage.write(
          key: TokenStorageKeys.biometricEmail,
          value: 'a@b.com',
        ),
      ).called(1);
      verify(
        () => secureStorage.write(
          key: TokenStorageKeys.biometricPassword,
          value: 'pass',
        ),
      ).called(1);
    });

    test('borra las dos claves al desactivar el opt-in', () async {
      // Arrange
      when(
        () => secureStorage.delete(key: TokenStorageKeys.biometricEmail),
      ).thenAnswer((_) async {});
      when(
        () => secureStorage.delete(key: TokenStorageKeys.biometricPassword),
      ).thenAnswer((_) async {});

      // Act
      await repository.clearBiometricCredentials();

      // Assert
      verify(
        () => secureStorage.delete(key: TokenStorageKeys.biometricEmail),
      ).called(1);
      verify(
        () => secureStorage.delete(key: TokenStorageKeys.biometricPassword),
      ).called(1);
    });

    test('hasBiometricCredentials es true si hay un email guardado', () async {
      // Arrange
      when(
        () => secureStorage.read(key: TokenStorageKeys.biometricEmail),
      ).thenAnswer((_) async => 'a@b.com');

      // Act & Assert
      expect(await repository.hasBiometricCredentials(), isTrue);
    });

    test('hasBiometricCredentials es false sin credenciales guardadas',
        () async {
      // Arrange
      when(
        () => secureStorage.read(key: TokenStorageKeys.biometricEmail),
      ).thenAnswer((_) async => null);

      // Act & Assert
      expect(await repository.hasBiometricCredentials(), isFalse);
    });

    test('readBiometricCredentials devuelve el par email/password guardado',
        () async {
      // Arrange
      when(
        () => secureStorage.read(key: TokenStorageKeys.biometricEmail),
      ).thenAnswer((_) async => 'a@b.com');
      when(
        () => secureStorage.read(key: TokenStorageKeys.biometricPassword),
      ).thenAnswer((_) async => 'pass');

      // Act
      final result = await repository.readBiometricCredentials();

      // Assert
      expect(result, isNotNull);
      expect(result!.email, 'a@b.com');
      expect(result.password, 'pass');
    });

    test(
      'readBiometricCredentials es null si falta cualquiera de las dos claves',
      () async {
        // Arrange
        when(
          () => secureStorage.read(key: TokenStorageKeys.biometricEmail),
        ).thenAnswer((_) async => 'a@b.com');
        when(
          () => secureStorage.read(key: TokenStorageKeys.biometricPassword),
        ).thenAnswer((_) async => null);

        // Act & Assert
        expect(await repository.readBiometricCredentials(), isNull);
      },
    );
  });

  group('fetchScope', () {
    test('devuelve el UserSummary mapeado desde GET /auth/scope', () async {
      // Arrange
      when(
        () => dio.get<Map<String, dynamic>>('/auth/scope'),
      ).thenAnswer(
        (_) async => jsonResponse('/auth/scope', {
          'user': {
            'id': 'ref-uuid-1',
            'email': 'user@test.com',
            'firstName': 'Ana',
            'lastName': 'Pérez',
          },
          'roles': <Map<String, dynamic>>[],
          'permissions': <Map<String, dynamic>>[],
        }),
      );

      // Act
      final result = await repository.fetchScope();

      // Assert
      expect(result.referenceId, 'ref-uuid-1');
      expect(result.email, 'user@test.com');
    });

    test(
      'lanza SessionExpiredFailure cuando el backend responde 401 (refresh ya falló)',
      () async {
        // Arrange
        when(() => dio.get<Map<String, dynamic>>('/auth/scope')).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/auth/scope'),
            response: Response(
              requestOptions: RequestOptions(path: '/auth/scope'),
              statusCode: 401,
            ),
          ),
        );

        // Act & Assert
        await expectLater(
          repository.fetchScope(),
          throwsA(isA<SessionExpiredFailure>()),
        );
      },
    );

    test(
      'lanza ScopeUnavailableFailure ante 5xx o sin conexión (nunca cierra sesión)',
      () async {
        // Arrange
        when(() => dio.get<Map<String, dynamic>>('/auth/scope')).thenThrow(
          DioException(
            requestOptions: RequestOptions(path: '/auth/scope'),
            type: DioExceptionType.connectionError,
          ),
        );

        // Act & Assert
        await expectLater(
          repository.fetchScope(),
          throwsA(isA<ScopeUnavailableFailure>()),
        );
      },
    );
  });
}
