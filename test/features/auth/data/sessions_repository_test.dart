// Suite: repositorio de sesiones activas
// Casos: CP-MOB-AUTH-020..023 (ver test/qa/casos/CP-AUTH.md)
// Tipo: unitaria   Prioridad: P1
// Precondiciones: Dio mockeado
// Trazabilidad: AUTH-1 sesiones por dispositivo; specs/auth-and-session.md

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';
import 'package:tekoapp_mobile/features/auth/data/sessions_repository.dart';
import 'package:tekoapp_mobile/features/auth/models/session_failure.dart';

class _MockDio extends Mock implements Dio {}

void main() {
  late _MockDio dio;
  late SessionsRepository repository;

  setUp(() {
    dio = _MockDio();
    when(() => dio.interceptors).thenReturn(Interceptors());
    repository = SessionsRepository(ApiClient(dio: dio));
  });

  Response<T> response<T>(T data) =>
      Response<T>(requestOptions: RequestOptions(), data: data);

  DioException httpError(int status, [Map<String, dynamic>? error]) {
    final options = RequestOptions();
    return DioException(
      requestOptions: options,
      response: Response<dynamic>(
        requestOptions: options,
        statusCode: status,
        data: {'success': false, 'error': error},
      ),
    );
  }

  group('fetchSessions', () {
    test('lee las sesiones con userAgent e ip opcionales', () async {
      // Arrange
      when(() => dio.get<List<dynamic>>('/auth/sessions')).thenAnswer(
        (_) async => response<List<dynamic>>([
          {
            'id': 's-1',
            'userAgent': null,
            'ip': null,
            'createdAt': '2026-12-01T10:00:00.000Z',
            'lastUsedAt': '2026-12-30T10:00:00.000Z',
            'expiresAt': '2027-01-30T10:00:00.000Z',
            'current': true,
          },
        ]),
      );

      // Act
      final sessions = await repository.fetchSessions();

      // Assert
      expect(sessions.single.id, 's-1');
      expect(sessions.single.userAgent, isNull);
      expect(sessions.single.ip, isNull);
      expect(sessions.single.current, isTrue);
      expect(sessions.single.lastUsedAt, DateTime.utc(2026, 12, 30, 10));
    });

    test('sin conexión y con error del servidor son fallos distintos',
        () async {
      when(() => dio.get<List<dynamic>>('/auth/sessions'))
          .thenThrow(DioException(requestOptions: RequestOptions()));
      await expectLater(
        repository.fetchSessions(),
        throwsA(isA<SessionNoConnectionFailure>()),
      );

      when(() => dio.get<List<dynamic>>('/auth/sessions'))
          .thenThrow(httpError(500));
      await expectLater(
        repository.fetchSessions(),
        throwsA(isA<SessionServiceFailure>()),
      );
    });
  });

  group('revokeSession', () {
    test('pide DELETE sobre la sesión indicada', () async {
      when(() => dio.delete<dynamic>('/auth/sessions/s-2'))
          .thenAnswer((_) async => response<dynamic>(null));

      await repository.revokeSession('s-2');

      verify(() => dio.delete<dynamic>('/auth/sessions/s-2')).called(1);
    });

    test('un 404 indica que ya no está activa', () async {
      when(() => dio.delete<dynamic>('/auth/sessions/s-2'))
          .thenThrow(httpError(404));

      await expectLater(
        repository.revokeSession('s-2'),
        throwsA(isA<SessionNotFoundFailure>()),
      );
    });
  });

  group('revokeOtherSessions', () {
    const path = '/auth/sessions/revoke-others';

    test('devuelve cuántas sesiones se cerraron', () async {
      when(() => dio.post<Map<String, dynamic>>(path)).thenAnswer(
        (_) async => response<Map<String, dynamic>>({'revoked': 3}),
      );

      expect(await repository.revokeOtherSessions(), 3);
    });

    test('un 409 CURRENT_SESSION_UNKNOWN pide volver a ingresar', () async {
      for (final key in ['code', 'errorCode']) {
        when(() => dio.post<Map<String, dynamic>>(path))
            .thenThrow(httpError(409, {key: 'CURRENT_SESSION_UNKNOWN'}));

        await expectLater(
          repository.revokeOtherSessions(),
          throwsA(isA<CurrentSessionUnknownFailure>()),
        );
      }
    });

    test('otro 409 es un error del servicio', () async {
      when(() => dio.post<Map<String, dynamic>>(path))
          .thenThrow(httpError(409, {'code': 'OTHER'}));

      await expectLater(
        repository.revokeOtherSessions(),
        throwsA(isA<SessionServiceFailure>()),
      );
    });
  });
}
