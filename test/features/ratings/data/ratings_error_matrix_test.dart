// Suite: RatingsRepository — matriz de errores de POST /ratings (W4, M7).
// Casos: CP-MOB-RAT-001..004 (ver test/qa/casos/CP-RAT.md)
// Tipo: unitaria   Prioridad: P1
// Trazabilidad: DEF-MOB-002 (el detalle por campo de un 400 no llegaba al usuario).

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';
import 'package:tekoapp_mobile/features/ratings/data/ratings_repository.dart';
import 'package:tekoapp_mobile/features/ratings/models/rating_failure.dart';

class _MockDio extends Mock implements Dio {}

void main() {
  late _MockDio dio;
  late RatingsRepository repository;

  setUp(() {
    dio = _MockDio();
    when(() => dio.interceptors).thenReturn(Interceptors());
    repository = RatingsRepository(ApiClient(dio: dio));
  });

  Future<RatingFailure> failWith(DioException error) async {
    when(
      () =>
          dio.post<Map<String, dynamic>>('/ratings', data: any(named: 'data')),
    ).thenThrow(error);
    try {
      await repository.rateProfessional(
        professionalReferenceId: 'prof-uuid-1',
        serviceReferenceId: 'svc-uuid-1',
        rating: 5,
      );
    } on RatingFailure catch (failure) {
      return failure;
    }
    fail('debía lanzar un RatingFailure');
  }

  DioException http(
    int status, {
    String message = 'msg',
    List<String>? errors,
  }) =>
      DioException(
        requestOptions: RequestOptions(path: '/ratings'),
        response: Response(
          requestOptions: RequestOptions(path: '/ratings'),
          statusCode: status,
          data: {
            'success': false,
            'error': {
              'code': status,
              'message': message,
              if (errors != null) 'errors': errors,
            },
          },
        ),
      );

  // CP-MOB-RAT-001
  test('400 de validación expone el detalle por campo, no el mensaje genérico',
      () async {
    final failure = await failWith(
      http(
        400,
        message: 'Múltiples errores de validación',
        errors: ['comment must be a string'],
      ),
    );
    expect(
      failure,
      isA<RatingValidationFailure>().having(
        (f) => f.backendMessage,
        'backendMessage',
        'comment must be a string',
      ),
    );
  });

  // CP-MOB-RAT-002
  test('409 (doble calificación) conserva el mensaje explicado del backend',
      () async {
    final failure =
        await failWith(http(409, message: 'Ya calificaste este servicio'));
    expect(
      failure,
      isA<RatingValidationFailure>().having(
        (f) => f.backendMessage,
        'backendMessage',
        'Ya calificaste este servicio',
      ),
    );
  });

  // CP-MOB-RAT-003
  for (final status in [401, 403, 404]) {
    test(
        '$status se clasifica como falla de negocio con el mensaje del backend',
        () async {
      final failure = await failWith(http(status, message: 'detalle $status'));
      expect(
        failure,
        isA<RatingValidationFailure>().having(
          (f) => f.backendMessage,
          'backendMessage',
          'detalle $status',
        ),
      );
    });
  }

  // CP-MOB-RAT-004
  test('sin red y 5xx se clasifican como servicio no disponible', () async {
    expect(
      await failWith(
        DioException(
          requestOptions: RequestOptions(path: '/ratings'),
          type: DioExceptionType.connectionError,
        ),
      ),
      isA<RatingServiceUnavailableFailure>(),
    );
    expect(await failWith(http(500)), isA<RatingServiceUnavailableFailure>());
  });
}
