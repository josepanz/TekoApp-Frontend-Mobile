import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/auth/bearer_auth_interceptor.dart';
import 'package:tekoapp_mobile/core/auth/public_client_routes.dart';
import 'package:tekoapp_mobile/core/auth/token_storage_keys.dart';

class _MockSecureStorage extends Mock implements FlutterSecureStorage {}

class _MockHandler extends Mock implements RequestInterceptorHandler {}

// Suite: credenciales por ruta (Bearer de usuario o X-Client-Id).
// Casos: CP-MOB-AUTH-064 (ver test/qa/casos/CP-AUTH.md)
// Tipo: unitaria   Prioridad: P0
// Precondiciones: secure storage simulado.
// Trazabilidad: clientes públicos del backend.
void main() {
  late _MockSecureStorage secureStorage;
  late BearerAuthInterceptor interceptor;
  late _MockHandler handler;

  setUp(() {
    secureStorage = _MockSecureStorage();
    interceptor = BearerAuthInterceptor(secureStorage: secureStorage);
    handler = _MockHandler();
  });

  test(
    'adjunta el Bearer token cuando hay uno guardado y la request no trae Authorization propio',
    () async {
      // Arrange
      when(
        () => secureStorage.read(key: TokenStorageKeys.accessToken),
      ).thenAnswer((_) async => 'token-123');
      final options = RequestOptions(path: '/auth/scope');

      // Act
      interceptor.onRequest(options, handler);
      await pumpEventQueue();

      // Assert
      expect(options.headers['Authorization'], 'Bearer token-123');
      verify(() => handler.next(options)).called(1);
    },
  );

  test('no adjunta nada cuando no hay token guardado', () async {
    // Arrange
    when(
      () => secureStorage.read(key: TokenStorageKeys.accessToken),
    ).thenAnswer((_) async => null);
    final options = RequestOptions(path: '/countries');

    // Act
    interceptor.onRequest(options, handler);
    await pumpEventQueue();

    // Assert
    expect(options.headers.containsKey('Authorization'), isFalse);
    expect(options.headers.containsKey('X-Client-Id'), isFalse);
    verify(() => handler.next(options)).called(1);
  });

  test('no pisa un Authorization ya seteado en una ruta de usuario', () async {
    // Arrange
    final options = RequestOptions(
      path: '/auth/scope',
      headers: {'Authorization': 'Bearer otro-token'},
    );

    // Act
    interceptor.onRequest(options, handler);
    await pumpEventQueue();

    // Assert
    expect(options.headers['Authorization'], 'Bearer otro-token');
    verifyNever(() => secureStorage.read(key: any(named: 'key')));
    verify(() => handler.next(options)).called(1);
  });

  for (final path in publicClientPaths) {
    test('identifica la app y no manda Authorization en $path', () async {
      // Arrange
      final options = RequestOptions(
        path: path,
        headers: {'Authorization': 'Bearer token-viejo'},
      );

      // Act
      interceptor.onRequest(options, handler);
      await pumpEventQueue();

      // Assert
      expect(options.headers['X-Client-Id'], 'tekoapp-mobile');
      expect(options.headers.containsKey('Authorization'), isFalse);
      verifyNever(() => secureStorage.read(key: any(named: 'key')));
      verify(() => handler.next(options)).called(1);
    });
  }

  test('las rutas previas a la sesión son las 15 del contrato del backend', () {
    expect(publicClientPaths, hasLength(15));
  });
}
