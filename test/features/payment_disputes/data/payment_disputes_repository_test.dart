// Suite: PaymentDisputesRepository — historial, apertura y retiro de disputas de un pago.
// Casos: CP-MOB-DSP-001..008 (ver test/qa/casos/CP-DSP.md)
// Tipo: unitaria   Prioridad: P1
// Trazabilidad: DEF-MOB-006 (paridad con las disputas del portal web).

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';
import 'package:tekoapp_mobile/features/payment_disputes/data/payment_disputes_repository.dart';
import 'package:tekoapp_mobile/features/payment_disputes/models/dispute_enums.dart';
import 'package:tekoapp_mobile/features/payment_disputes/models/dispute_failure.dart';

class _MockDio extends Mock implements Dio {}

Map<String, dynamic> disputeJson({
  String status = 'OPEN',
  String? resolution,
  num? refundAmount,
}) =>
    {
      'referenceId': 'dsp-uuid-1',
      'paymentReferenceId': 'pay-uuid-1',
      'reason': 'POOR_SERVICE_QUALITY',
      'description': 'El trabajo quedó mal terminado',
      'evidenceKeys': <String>[],
      'status': status,
      'openedBy': {
        'referenceId': 'user-uuid-1',
        'firstName': 'Ana',
        'lastName': 'Pérez',
      },
      'adjudicatedBy': status == 'OPEN'
          ? null
          : {
              'referenceId': 'staff-uuid-1',
              'firstName': 'Luis',
              'lastName': 'Gómez',
            },
      'resolution': resolution,
      'resolutionNotes': resolution == null ? null : 'Se acordó el reembolso',
      'refundAmount': refundAmount,
      'resolvedAt': resolution == null ? null : '2026-12-20T10:00:00.000Z',
      'createdAt': '2026-12-19T10:00:00.000Z',
    };

DioException httpError(int status, {String? message}) => DioException(
      requestOptions: RequestOptions(path: '/x'),
      response: Response(
        requestOptions: RequestOptions(path: '/x'),
        statusCode: status,
        data: {
          'success': false,
          'error': {'code': status, if (message != null) 'message': message},
        },
      ),
    );

void main() {
  late _MockDio dio;
  late PaymentDisputesRepository repository;

  setUp(() {
    dio = _MockDio();
    when(() => dio.interceptors).thenReturn(Interceptors());
    repository = PaymentDisputesRepository(ApiClient(dio: dio));
  });

  Response<T> ok<T>(String path, T data) =>
      Response(requestOptions: RequestOptions(path: path), data: data);

  group('fetchForPayment', () {
    test('parsea el historial del envelope { data: [...] }', () async {
      // Arrange
      when(
        () => dio.get<Map<String, dynamic>>('/payments/pay-uuid-1/disputes'),
      ).thenAnswer(
        (_) async => ok('/payments/pay-uuid-1/disputes', {
          'data': [
            disputeJson(
              status: 'RESOLVED',
              resolution: 'PARTIAL_REFUND',
              refundAmount: 25000,
            ),
          ],
        }),
      );

      // Act
      final result = await repository.fetchForPayment('pay-uuid-1');

      // Assert
      expect(result, hasLength(1));
      expect(result.single.status, DisputeStatus.resolved);
      expect(result.single.resolution, DisputeResolution.partialRefund);
      expect(result.single.refundAmount, 25000);
      expect(result.single.adjudicatedBy?.fullName, 'Luis Gómez');
      expect(result.single.openedBy.referenceId, 'user-uuid-1');
    });

    test('un pago sin disputas devuelve lista vacía, no error', () async {
      // Arrange
      when(
        () => dio.get<Map<String, dynamic>>('/payments/pay-uuid-1/disputes'),
      ).thenAnswer(
        (_) async => ok('/payments/pay-uuid-1/disputes', {'data': []}),
      );

      // Act
      final result = await repository.fetchForPayment('pay-uuid-1');

      // Assert
      expect(result, isEmpty);
    });

    test(
        '403 (no es parte del pago) es DisputeValidationFailure con el mensaje',
        () async {
      // Arrange
      when(
        () => dio.get<Map<String, dynamic>>('/payments/pay-uuid-1/disputes'),
      ).thenThrow(httpError(403, message: 'No sos parte de este pago'));

      // Act & Assert
      await expectLater(
        repository.fetchForPayment('pay-uuid-1'),
        throwsA(
          isA<DisputeValidationFailure>().having(
            (f) => f.backendMessage,
            'mensaje',
            'No sos parte de este pago',
          ),
        ),
      );
    });

    test('sin red es DisputeServiceUnavailableFailure', () async {
      // Arrange
      when(
        () => dio.get<Map<String, dynamic>>('/payments/pay-uuid-1/disputes'),
      ).thenThrow(
        DioException(
          requestOptions: RequestOptions(path: '/x'),
          type: DioExceptionType.connectionError,
        ),
      );

      // Act & Assert
      await expectLater(
        repository.fetchForPayment('pay-uuid-1'),
        throwsA(isA<DisputeServiceUnavailableFailure>()),
      );
    });
  });

  group('open', () {
    test('manda reason y description a POST /payments/:id/disputes', () async {
      // Arrange
      when(
        () => dio.post<Map<String, dynamic>>(
          '/payments/pay-uuid-1/disputes',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => ok('/payments/pay-uuid-1/disputes', disputeJson()),
      );

      // Act
      final dispute = await repository.open(
        'pay-uuid-1',
        reason: DisputeReason.poorServiceQuality,
        description: 'El trabajo quedó mal terminado',
      );

      // Assert
      expect(dispute.status, DisputeStatus.open);
      final sent = verify(
        () => dio.post<Map<String, dynamic>>(
          '/payments/pay-uuid-1/disputes',
          data: captureAny(named: 'data'),
        ),
      ).captured.single as Map<String, dynamic>;
      expect(sent, {
        'reason': 'POOR_SERVICE_QUALITY',
        'description': 'El trabajo quedó mal terminado',
      });
    });

    test('409 (ya hay una disputa activa) es DisputeConflictFailure', () async {
      // Arrange
      when(
        () => dio.post<Map<String, dynamic>>(
          '/payments/pay-uuid-1/disputes',
          data: any(named: 'data'),
        ),
      ).thenThrow(httpError(409, message: 'Ya hay una disputa abierta'));

      // Act & Assert
      await expectLater(
        repository.open(
          'pay-uuid-1',
          reason: DisputeReason.fraud,
          description: 'descripción válida',
        ),
        throwsA(
          isA<DisputeConflictFailure>().having(
            (f) => f.backendMessage,
            'mensaje',
            'Ya hay una disputa abierta',
          ),
        ),
      );
    });

    test('400 (pago no disputable) es DisputeValidationFailure', () async {
      // Arrange
      when(
        () => dio.post<Map<String, dynamic>>(
          '/payments/pay-uuid-1/disputes',
          data: any(named: 'data'),
        ),
      ).thenThrow(httpError(400, message: 'El pago no se puede disputar'));

      // Act & Assert
      await expectLater(
        repository.open(
          'pay-uuid-1',
          reason: DisputeReason.other,
          description: 'descripción válida',
        ),
        throwsA(isA<DisputeValidationFailure>()),
      );
    });
  });

  group('withdraw', () {
    test('POST .../withdraw devuelve la disputa retirada', () async {
      // Arrange
      when(
        () => dio.post<Map<String, dynamic>>(
          '/payments/pay-uuid-1/disputes/dsp-uuid-1/withdraw',
        ),
      ).thenAnswer(
        (_) async => ok(
          '/payments/pay-uuid-1/disputes/dsp-uuid-1/withdraw',
          disputeJson(status: 'WITHDRAWN'),
        ),
      );

      // Act
      final dispute = await repository.withdraw('pay-uuid-1', 'dsp-uuid-1');

      // Assert
      expect(dispute.status, DisputeStatus.withdrawn);
    });

    test('409 (el staff ya la tomó) es DisputeConflictFailure', () async {
      // Arrange
      when(
        () => dio.post<Map<String, dynamic>>(
          '/payments/pay-uuid-1/disputes/dsp-uuid-1/withdraw',
        ),
      ).thenThrow(httpError(409));

      // Act & Assert
      await expectLater(
        repository.withdraw('pay-uuid-1', 'dsp-uuid-1'),
        throwsA(isA<DisputeConflictFailure>()),
      );
    });
  });
}
