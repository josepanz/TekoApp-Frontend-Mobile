// Suite: RefundRequestsRepository — solicitudes de reembolso del pagador.
// Casos: CP-MOB-PAY-030..034 (ver test/qa/casos/CP-PAY.md)
// Tipo: unitaria   Prioridad: P0
// Precondiciones: Dio mockeado (mocktail); sin red.

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';
import 'package:tekoapp_mobile/features/payments/data/refund_requests_repository.dart';
import 'package:tekoapp_mobile/features/payments/models/payment_failure.dart';
import 'package:tekoapp_mobile/features/payments/models/refund_request.dart';

class _MockDio extends Mock implements Dio {}

Map<String, dynamic> _requestJson({
  String referenceId = 'rr-1',
  String status = 'PENDING',
}) =>
    {
      'referenceId': referenceId,
      'paymentReferenceId': 'pay-1',
      'amount': 40000,
      'reason': 'El trabajo no se terminó',
      'status': status,
      'createdAt': '2026-12-28T10:00:00.000Z',
    };

void main() {
  late _MockDio dio;
  late RefundRequestsRepository repository;

  setUp(() {
    dio = _MockDio();
    when(() => dio.interceptors).thenReturn(Interceptors());
    repository = RefundRequestsRepository(ApiClient(dio: dio));
  });

  Response<Map<String, dynamic>> ok(Map<String, dynamic> data) => Response(
        requestOptions: RequestOptions(),
        data: data,
      );

  DioException failure(int statusCode) => DioException(
        requestOptions: RequestOptions(),
        response: Response(
          requestOptions: RequestOptions(),
          statusCode: statusCode,
        ),
      );

  test('fetchMine recorre todas las páginas de GET /refund-requests/me',
      () async {
    // Arrange
    for (final page in [1, 2]) {
      when(
        () => dio.get<Map<String, dynamic>>(
          '/refund-requests/me',
          queryParameters: {'page': page, 'pageSize': 100},
        ),
      ).thenAnswer(
        (_) async => ok({
          'data': [_requestJson(referenceId: 'rr-$page')],
          'pagination': {'total': 2, 'page': page, 'totalPages': 2},
        }),
      );
    }

    // Act
    final result = await repository.fetchMine();

    // Assert
    expect(result.map((r) => r.referenceId), ['rr-1', 'rr-2']);
    expect(result.first.status, RefundRequestStatus.pending);
    expect(result.first.amount, 40000);
  });

  test('create sin monto manda solo el motivo', () async {
    // Arrange
    when(
      () => dio.post<Map<String, dynamic>>(
        '/payments/pay-1/refund-requests',
        data: any(named: 'data'),
      ),
    ).thenAnswer((_) async => ok(_requestJson()));

    // Act
    await repository.create('pay-1', reason: 'El trabajo no se terminó');

    // Assert
    verify(
      () => dio.post<Map<String, dynamic>>(
        '/payments/pay-1/refund-requests',
        data: {'reason': 'El trabajo no se terminó'},
      ),
    ).called(1);
  });

  test('create clasifica 409 como conflicto y 400 como validación', () async {
    // Arrange
    final statuses = [409, 400];
    when(
      () => dio.post<Map<String, dynamic>>(
        '/payments/pay-1/refund-requests',
        data: any(named: 'data'),
      ),
    ).thenAnswer((_) async => throw failure(statuses.removeAt(0)));

    // Act & Assert
    await expectLater(
      repository.create('pay-1', reason: 'motivo suficiente'),
      throwsA(isA<PaymentConflictFailure>()),
    );
    await expectLater(
      repository.create('pay-1', reason: 'motivo suficiente', amount: 1),
      throwsA(isA<PaymentValidationFailure>()),
    );
  });

  test('cancel hace POST /refund-requests/:referenceId/cancel', () async {
    // Arrange
    when(
      () => dio.post<Map<String, dynamic>>('/refund-requests/rr-1/cancel'),
    ).thenAnswer((_) async => ok(_requestJson(status: 'CANCELLED')));

    // Act
    final result = await repository.cancel('rr-1');

    // Assert
    expect(result.status, RefundRequestStatus.cancelled);
  });
}
