import 'dart:async';
import 'dart:typed_data';

import 'package:cookie_jar/cookie_jar.dart';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';
import 'package:tekoapp_mobile/core/auth/refresh_token_interceptor.dart';
import 'package:tekoapp_mobile/core/auth/secure_cookie_storage.dart';
import 'package:tekoapp_mobile/core/auth/token_storage_keys.dart';

class _MockDio extends Mock implements Dio {}

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

class _MockErrorHandler extends Mock implements ErrorInterceptorHandler {}

// Suite: refresh automático, rotación de la cookie y expiración de sesión.
// Casos: CP-MOB-AUTH-012..017 (ver test/qa/casos/CP-AUTH.md)
// Tipo: unitaria/integración   Prioridad: P0
// Precondiciones: mocks de Dio; backend falso en memoria y secure storage en memoria.
// Trazabilidad: wave AUTH-1 (sesiones y rotación del backend), M-01.
void main() {
  late _MockDio dio;
  late _MockSecureStorage secureStorage;
  late RefreshTokenInterceptor interceptor;
  late _MockErrorHandler handler;

  setUpAll(() {
    registerFallbackValue(RequestOptions(path: '/'));
    registerFallbackValue(Options());
    registerFallbackValue(
      Response<dynamic>(requestOptions: RequestOptions(path: '/')),
    );
  });

  setUp(() {
    dio = _MockDio();
    secureStorage = _MockSecureStorage();
    interceptor = RefreshTokenInterceptor(dio, secureStorage: secureStorage);
    handler = _MockErrorHandler();
  });

  DioException unauthorizedError(String path) => DioException(
        requestOptions: RequestOptions(path: path),
        response: Response(
          requestOptions: RequestOptions(path: path),
          statusCode: 401,
        ),
      );

  test('deja pasar el error sin intentar refrescar si no es 401', () async {
    // Arrange
    final error = DioException(
      requestOptions: RequestOptions(path: '/auth/scope'),
      response: Response(
        requestOptions: RequestOptions(path: '/auth/scope'),
        statusCode: 500,
      ),
    );

    // Act
    interceptor.onError(error, handler);
    await pumpEventQueue();

    // Assert
    verify(() => handler.next(error)).called(1);
    verifyNever(
      () => dio.post<Map<String, dynamic>>(
        any(),
        options: any(named: 'options'),
      ),
    );
  });

  test(
    'deja pasar el error sin refrescar si el 401 viene del propio refresh-token',
    () async {
      // Arrange
      final error = unauthorizedError('/auth/refresh-token');

      // Act
      interceptor.onError(error, handler);
      await pumpEventQueue();

      // Assert
      verify(() => handler.next(error)).called(1);
      verifyNever(
        () => dio.post<Map<String, dynamic>>(
          any(),
          options: any(named: 'options'),
        ),
      );
    },
  );

  test(
    'refresca el accessToken y reintenta el request original en un 401',
    () async {
      // Arrange
      final error = unauthorizedError('/auth/scope');
      when(
        () => dio.post<Map<String, dynamic>>(
          '/auth/refresh-token',
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: '/auth/refresh-token'),
          data: {'accessToken': 'new-token'},
        ),
      );
      when(
        () => secureStorage.write(
          key: TokenStorageKeys.accessToken,
          value: 'new-token',
        ),
      ).thenAnswer((_) async {});
      final retryResponse = Response<dynamic>(
        requestOptions: RequestOptions(path: '/auth/scope'),
        data: {'ok': true},
      );
      when(() => dio.fetch<dynamic>(any()))
          .thenAnswer((_) async => retryResponse);

      // Act
      interceptor.onError(error, handler);
      await pumpEventQueue();

      // Assert
      verify(
        () => secureStorage.write(
          key: TokenStorageKeys.accessToken,
          value: 'new-token',
        ),
      ).called(1);
      verify(() => handler.resolve(retryResponse)).called(1);
    },
  );

  test(
    'limpia el accessToken y deja pasar el error original si el refresh también falla',
    () async {
      // Arrange
      final error = unauthorizedError('/auth/scope');
      when(
        () => dio.post<Map<String, dynamic>>(
          '/auth/refresh-token',
          options: any(named: 'options'),
        ),
      ).thenThrow(unauthorizedError('/auth/refresh-token'));
      when(
        () => secureStorage.delete(key: TokenStorageKeys.accessToken),
      ).thenAnswer((_) async {});

      // Act
      interceptor.onError(error, handler);
      await pumpEventQueue();

      // Assert
      verify(
        () => secureStorage.delete(key: TokenStorageKeys.accessToken),
      ).called(1);
      verify(() => handler.next(error)).called(1);
    },
  );

  test(
    'dos 401 casi simultáneos comparten un solo refresh en vuelo (M-01)',
    () async {
      // Arrange — dos requests distintos expiran a la vez; el POST de refresh no
      // resuelve hasta que lo completamos a mano, para simular la concurrencia real.
      final firstError = unauthorizedError('/services');
      final secondError = unauthorizedError('/ratings');
      final refreshCompleter = Completer<Response<Map<String, dynamic>>>();
      when(
        () => dio.post<Map<String, dynamic>>(
          '/auth/refresh-token',
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) => refreshCompleter.future);
      when(
        () => secureStorage.write(
          key: TokenStorageKeys.accessToken,
          value: 'new-token',
        ),
      ).thenAnswer((_) async {});
      when(() => dio.fetch<dynamic>(any())).thenAnswer(
        (invocation) async => Response<dynamic>(
          requestOptions:
              invocation.positionalArguments.first as RequestOptions,
          data: {'ok': true},
        ),
      );

      // Act
      interceptor.onError(firstError, handler);
      interceptor.onError(secondError, handler);
      await pumpEventQueue();
      refreshCompleter.complete(
        Response(
          requestOptions: RequestOptions(path: '/auth/refresh-token'),
          data: {'accessToken': 'new-token'},
        ),
      );
      await pumpEventQueue();

      // Assert — un solo POST de refresh, ambos requests reintentados.
      verify(
        () => dio.post<Map<String, dynamic>>(
          '/auth/refresh-token',
          options: any(named: 'options'),
        ),
      ).called(1);
      verify(() => handler.resolve(any())).called(2);
    },
  );

  test(
    'si el refresh en vuelo falla, los dos 401 concurrentes reciben su error '
    'original y el token se limpia una sola vez (M-01)',
    () async {
      // Arrange
      final firstError = unauthorizedError('/services');
      final secondError = unauthorizedError('/ratings');
      final refreshCompleter = Completer<Response<Map<String, dynamic>>>();
      when(
        () => dio.post<Map<String, dynamic>>(
          '/auth/refresh-token',
          options: any(named: 'options'),
        ),
      ).thenAnswer((_) => refreshCompleter.future);
      when(
        () => secureStorage.delete(key: TokenStorageKeys.accessToken),
      ).thenAnswer((_) async {});

      // Act
      interceptor.onError(firstError, handler);
      interceptor.onError(secondError, handler);
      await pumpEventQueue();
      refreshCompleter.completeError(
        unauthorizedError('/auth/refresh-token'),
      );
      await pumpEventQueue();

      // Assert
      verify(
        () => dio.post<Map<String, dynamic>>(
          '/auth/refresh-token',
          options: any(named: 'options'),
        ),
      ).called(1);
      verify(
        () => secureStorage.delete(key: TokenStorageKeys.accessToken),
      ).called(1);
      verify(() => handler.next(firstError)).called(1);
      verify(() => handler.next(secondError)).called(1);
    },
  );

  test('refreshAccessToken comparte un único POST entre llamadas concurrentes',
      () async {
    // Arrange
    final response = Completer<Response<Map<String, dynamic>>>();
    when(
      () => dio.post<Map<String, dynamic>>(
        '/auth/refresh-token',
        options: any(named: 'options'),
      ),
    ).thenAnswer((_) => response.future);
    when(
      () => secureStorage.write(
        key: TokenStorageKeys.accessToken,
        value: 'new-token',
      ),
    ).thenAnswer((_) async {});

    // Act
    final first = interceptor.refreshAccessToken();
    final second = interceptor.refreshAccessToken();
    response.complete(
      Response(
        requestOptions: RequestOptions(path: '/auth/refresh-token'),
        data: {'accessToken': 'new-token'},
      ),
    );

    // Assert
    expect(await first, 'new-token');
    expect(await second, 'new-token');
    verify(
      () => dio.post<Map<String, dynamic>>(
        '/auth/refresh-token',
        options: any(named: 'options'),
      ),
    ).called(1);
  });

  test('no intenta refrescar cuando el 401 viene del logout', () async {
    // Arrange
    final error = unauthorizedError('/auth/logout');

    // Act
    interceptor.onError(error, handler);
    await pumpEventQueue();

    // Assert
    verify(() => handler.next(error)).called(1);
    verifyNever(
      () => dio.post<Map<String, dynamic>>(
        any(),
        options: any(named: 'options'),
      ),
    );
  });

  test('no intenta refrescar cuando el 401 viene del segundo paso del login',
      () async {
    // Arrange
    final error = unauthorizedError('/auth/login/mfa');

    // Act
    interceptor.onError(error, handler);
    await pumpEventQueue();

    // Assert
    verify(() => handler.next(error)).called(1);
    verifyNever(
      () => dio.post<Map<String, dynamic>>(
        any(),
        options: any(named: 'options'),
      ),
    );
  });

  group('rotación y expiración de la sesión (cliente HTTP real)', () {
    late _FakeBackend backend;
    late int expirations;

    PersistCookieJar newCookieJar() =>
        PersistCookieJar(storage: SecureCookieStorage());

    Future<ApiClient> newClient(CookieJar jar) async {
      final rawDio = Dio(BaseOptions(baseUrl: 'https://api.test/v1'))
        ..httpClientAdapter = backend;
      return ApiClient(
        dio: rawDio,
        cookieJar: jar,
        onSessionExpired: () => expirations++,
      );
    }

    Future<String?> storedAccessToken() =>
        const FlutterSecureStorage().read(key: TokenStorageKeys.accessToken);

    setUp(() async {
      TestWidgetsFlutterBinding.ensureInitialized();
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({
        TokenStorageKeys.accessToken: 'access-0',
      });
      backend = _FakeBackend();
      expirations = 0;
      await newCookieJar().saveFromResponse(
        Uri.parse('https://api.test/v1/auth/login'),
        [Cookie('refreshToken', 'refresh-0')..path = '/'],
      );
    });

    test(
      'guarda la cookie rotada, la usa en el siguiente refresh y reintenta '
      'con el accessToken nuevo',
      () async {
        // Arrange
        final client = await newClient(newCookieJar());

        // Act — dos expiraciones seguidas del access token.
        final first = await client.raw.get<dynamic>('/services');
        backend.expireAccessToken();
        final second = await client.raw.get<dynamic>('/services');

        // Assert
        expect(first.statusCode, 200);
        expect(second.statusCode, 200);
        expect(backend.refreshCookies, ['refresh-0', 'refresh-1']);
        expect(backend.bearers.last, 'Bearer access-2');
        expect(await storedAccessToken(), 'access-2');
        expect(expirations, 0);
      },
    );

    test('la cookie rotada sobrevive a un reinicio de la app', () async {
      // Arrange
      await (await newClient(newCookieJar())).raw.get<dynamic>('/services');

      // Act — jar y cliente nuevos sobre el mismo almacenamiento seguro.
      backend.expireAccessToken();
      await (await newClient(newCookieJar())).raw.get<dynamic>('/services');

      // Assert
      expect(backend.refreshCookies, ['refresh-0', 'refresh-1']);
    });

    test('un refresh con 401 borra el accessToken y avisa una sola vez',
        () async {
      // Arrange
      backend.refreshStatus = 401;
      final client = await newClient(newCookieJar());

      // Act
      final results = await Future.wait([
        client.raw.get<dynamic>('/services').then((_) => 200).catchError(
              (Object e) => (e as DioException).response!.statusCode!,
            ),
        client.raw.get<dynamic>('/ratings').then((_) => 200).catchError(
              (Object e) => (e as DioException).response!.statusCode!,
            ),
      ]);

      // Assert
      expect(results, [401, 401]);
      expect(await storedAccessToken(), isNull);
      expect(expirations, 1);
    });

    for (final status in [429, 500]) {
      test('un refresh con $status no da la sesión por vencida', () async {
        // Arrange
        backend.refreshStatus = status;
        final client = await newClient(newCookieJar());

        // Act
        final request = client.raw.get<dynamic>('/services');

        // Assert — llega el error del refresh, no el 401 original.
        await expectLater(
          request,
          throwsA(
            isA<DioException>().having(
              (e) => e.response?.statusCode,
              'status',
              status,
            ),
          ),
        );
        expect(await storedAccessToken(), 'access-0');
        expect(expirations, 0);
      });
    }

    test('si el reintento falla con 500 conserva el accessToken nuevo',
        () async {
      // Arrange
      backend.retryStatus = 500;
      final client = await newClient(newCookieJar());

      // Act
      final request = client.raw.post<dynamic>('/services');

      // Assert
      await expectLater(
        request,
        throwsA(
          isA<DioException>()
              .having((e) => e.response?.statusCode, 'status', 500),
        ),
      );
      expect(await storedAccessToken(), 'access-1');
      expect(expirations, 0);
    });

    test('un 401 que persiste tras refrescar no entra en bucle', () async {
      // Arrange
      backend.retryStatus = 401;
      final client = await newClient(newCookieJar());

      // Act
      final request = client.raw.get<dynamic>('/services');

      // Assert
      await expectLater(request, throwsA(isA<DioException>()));
      expect(backend.refreshCookies, hasLength(1));
    });
  });
}

/// Backend mínimo en memoria: el access token vigente es `access-N` y cada refresh rota la
/// cookie a `refresh-N`, igual que el backend real.
class _FakeBackend implements HttpClientAdapter {
  int _generation = 0;
  int _validAccess = 1;
  int refreshStatus = 200;
  int? retryStatus;
  final refreshCookies = <String>[];
  final bearers = <String>[];

  void expireAccessToken() => _validAccess = _generation + 1;

  ResponseBody _json(int status, String body, [Map<String, String>? cookie]) {
    return ResponseBody.fromString(
      body,
      status,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
        if (cookie != null)
          'set-cookie': [
            for (final c in cookie.entries) '${c.key}=${c.value}; Path=/',
          ],
      },
    );
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    if (options.path == '/auth/refresh-token') {
      final sent = '${options.headers['cookie']}';
      refreshCookies.add(sent.replaceFirst('refreshToken=', ''));
      if (refreshStatus != 200) return _json(refreshStatus, '{}');
      _generation++;
      return _json(
        200,
        '{"accessToken":"access-$_generation"}',
        {'refreshToken': 'refresh-$_generation'},
      );
    }
    final bearer = '${options.headers['Authorization']}';
    bearers.add(bearer);
    final refreshed = bearer != 'Bearer access-0';
    if (refreshed && retryStatus != null) return _json(retryStatus!, '{}');
    final ok =
        _generation >= _validAccess && bearer == 'Bearer access-$_generation';
    return _json(ok ? 200 : 401, '{}');
  }

  @override
  void close({bool force = false}) {}
}
