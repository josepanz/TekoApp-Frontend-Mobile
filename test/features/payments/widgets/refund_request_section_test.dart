// Suite: RefundRequestSection — solicitar, ver estado y cancelar un reembolso.
// Casos: CP-MOB-PAY-035..041 (ver test/qa/casos/CP-PAY.md)
// Tipo: widget   Prioridad: P0
// Precondiciones: Dio mockeado (mocktail); sin red.

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';
import 'package:tekoapp_mobile/core/api_client/api_client_provider.dart';
import 'package:tekoapp_mobile/features/payments/models/payment_status.dart';
import 'package:tekoapp_mobile/features/payments/widgets/refund_request_section.dart';
import 'package:tekoapp_mobile/l10n/app_localizations.dart';

class _MockDio extends Mock implements Dio {}

Map<String, dynamic> _requestJson({
  String status = 'PENDING',
  String? decisionReason,
}) =>
    {
      'referenceId': 'rr-1',
      'paymentReferenceId': 'pay-1',
      'reason': 'El trabajo no se terminó',
      'status': status,
      'decisionReason': decisionReason,
      'createdAt': '2026-12-28T10:00:00.000Z',
    };

void main() {
  late _MockDio dio;

  setUp(() {
    dio = _MockDio();
    when(() => dio.interceptors).thenReturn(Interceptors());
  });

  void stubList(List<Map<String, dynamic>> items) {
    when(
      () => dio.get<Map<String, dynamic>>(
        '/refund-requests/me',
        queryParameters: any(named: 'queryParameters'),
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(),
        data: {
          'data': items,
          'pagination': {'totalPages': 1},
        },
      ),
    );
  }

  Future<void> pump(
    WidgetTester tester, {
    PaymentStatus status = PaymentStatus.completed,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [apiClientProvider.overrideWithValue(ApiClient(dio: dio))],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: RefundRequestSection(
                paymentId: 'pay-1',
                paymentStatus: status,
                refundableAmount: 100000,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  const requestButton = Key('refund_request_button');

  Future<void> fillAndSubmit(
    WidgetTester tester, {
    required String reason,
    String amount = '',
  }) async {
    await tester.tap(find.byKey(requestButton));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('refund_request_reason_field')),
      reason,
    );
    await tester.enterText(
      find.byKey(const Key('refund_request_amount_field')),
      amount,
    );
    await tester.tap(find.byKey(const Key('refund_request_submit_button')));
    await tester.pumpAndSettle();
  }

  testWidgets('envía motivo y monto opcional', (tester) async {
    // Arrange
    stubList([]);
    when(
      () => dio.post<Map<String, dynamic>>(
        '/payments/pay-1/refund-requests',
        data: any(named: 'data'),
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(),
        data: _requestJson(),
      ),
    );
    await pump(tester);

    // Act
    await fillAndSubmit(tester, reason: 'No terminó el trabajo', amount: '500');

    // Assert
    verify(
      () => dio.post<Map<String, dynamic>>(
        '/payments/pay-1/refund-requests',
        data: {'reason': 'No terminó el trabajo', 'amount': 500.0},
      ),
    ).called(1);
    expect(find.text('Solicitud de reembolso enviada'), findsOneWidget);
  });

  testWidgets('valida motivo corto y monto mayor a lo reembolsable', (
    tester,
  ) async {
    // Arrange
    stubList([]);
    await pump(tester);

    // Act
    await fillAndSubmit(tester, reason: 'corto', amount: '100001');

    // Assert
    expect(
      find.text('Contanos el motivo (10 caracteres como mínimo)'),
      findsOneWidget,
    );
    expect(find.text('Ingresá un monto entre 1 y 100000'), findsOneWidget);
    verifyNever(
      () => dio.post<Map<String, dynamic>>(any(), data: any(named: 'data')),
    );
  });

  testWidgets('un 409 avisa que ya hay una solicitud pendiente', (
    tester,
  ) async {
    // Arrange
    stubList([]);
    when(
      () => dio.post<Map<String, dynamic>>(
        '/payments/pay-1/refund-requests',
        data: any(named: 'data'),
      ),
    ).thenAnswer(
      (_) async => throw DioException(
        requestOptions: RequestOptions(),
        response: Response(
          requestOptions: RequestOptions(),
          statusCode: 409,
        ),
      ),
    );
    await pump(tester);

    // Act
    await fillAndSubmit(tester, reason: 'No terminó el trabajo');

    // Assert
    expect(
      find.text('Ya hay una solicitud pendiente para este pago'),
      findsOneWidget,
    );
  });

  testWidgets('con una pendiente no ofrece pedir otra y permite cancelarla', (
    tester,
  ) async {
    // Arrange
    stubList([_requestJson()]);
    when(
      () => dio.post<Map<String, dynamic>>('/refund-requests/rr-1/cancel'),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(),
        data: _requestJson(status: 'CANCELLED'),
      ),
    );
    await pump(tester);
    expect(find.text('Pendiente'), findsOneWidget);
    expect(find.byKey(requestButton), findsNothing);

    // Act
    await tester.tap(find.byKey(const Key('refund_request_cancel_rr-1')));
    await tester.pumpAndSettle();

    // Assert
    verify(
      () => dio.post<Map<String, dynamic>>('/refund-requests/rr-1/cancel'),
    ).called(1);
    expect(find.text('Solicitud cancelada'), findsOneWidget);
  });

  testWidgets('muestra el rechazo con el motivo del staff', (tester) async {
    // Arrange
    stubList([
      _requestJson(status: 'REJECTED', decisionReason: 'Trabajo entregado'),
    ]);

    // Act
    await pump(tester);

    // Assert
    expect(find.text('Rechazada'), findsOneWidget);
    expect(
      find.text('Motivo de la decisión: Trabajo entregado'),
      findsOneWidget,
    );
    expect(find.byKey(requestButton), findsOneWidget);
  });

  testWidgets('un pago no reembolsable y sin solicitudes no muestra nada', (
    tester,
  ) async {
    // Arrange
    stubList([]);

    // Act
    await pump(tester, status: PaymentStatus.pending);

    // Assert
    expect(find.byKey(requestButton), findsNothing);
    expect(find.text('Reembolso'), findsNothing);
  });
}
