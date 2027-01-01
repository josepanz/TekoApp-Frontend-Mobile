// Suite: TipDialog — propina PERCENTAGE/FREE y matriz de errores (W4, M7).
// Casos: CP-MOB-RAT-010..016 (ver test/qa/casos/CP-RAT.md)
// Tipo: widget   Prioridad: P1
// Trazabilidad: DEF-MOB-003 (la config de propinas que falla dejaba una excepción sin manejar).

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';
import 'package:tekoapp_mobile/core/api_client/api_client_provider.dart';
import 'package:tekoapp_mobile/features/payments/widgets/payment_detail_screen.dart';
import 'package:tekoapp_mobile/l10n/app_localizations.dart';

class _MockDio extends Mock implements Dio {}

Future<void> _pumpScreen(WidgetTester tester, _MockDio dio) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [apiClientProvider.overrideWithValue(ApiClient(dio: dio))],
      child: const MaterialApp(
        locale: Locale('es'),
        localizationsDelegates: [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: PaymentDetailScreen(paymentId: 'pay-uuid-1'),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Map<String, dynamic> _paymentJson() => {
      'id': 1,
      'referenceId': 'pay-uuid-1',
      'userId': 1,
      'professionalId': 2,
      'serviceId': 'svc-uuid-1',
      'amount': 100000,
      'currencyCode': 'PYG',
      'fee': 0.0,
      'tax': 0.0,
      'totalAmount': 100000,
      'status': 'COMPLETED',
      'paymentMethod': 'CREDIT_CARD',
      'paymentProvider': 'STRIPE',
      'transactionId': 'txn-1',
      'platformFee': 0.0,
      'isRecurring': false,
      'createdAt': '2026-08-08T10:00:00.000Z',
      'tip': null,
    };

DioException _http(int status, String message, {List<String>? errors}) =>
    DioException(
      requestOptions: RequestOptions(path: '/x'),
      response: Response(
        requestOptions: RequestOptions(path: '/x'),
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

DioException get _noNetwork => DioException(
      requestOptions: RequestOptions(path: '/x'),
      type: DioExceptionType.connectionError,
    );

void main() {
  late _MockDio dio;

  setUp(() {
    dio = _MockDio();
    when(() => dio.interceptors).thenReturn(Interceptors());
    when(() => dio.get<Map<String, dynamic>>('/payments/pay-uuid-1'))
        .thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: '/payments/pay-uuid-1'),
        data: _paymentJson(),
      ),
    );
  });

  void stubConfig({bool isEnabled = true, bool isMandatory = false}) {
    when(() => dio.get<Map<String, dynamic>>('/tips/config')).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: '/tips/config'),
        data: {
          'isEnabled': isEnabled,
          'isMandatory': isMandatory,
          'suggestedPercentages': [10, 15],
          'allowFreeAmount': true,
        },
      ),
    );
  }

  Future<void> openDialog(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('payment_tip_button')));
    await tester.pumpAndSettle();
  }

  Future<void> submitFree(WidgetTester tester, String amount) async {
    await openDialog(tester);
    await tester.enterText(
      find.byKey(const Key('tip_custom_amount_field')),
      amount,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('tip_dialog_submit_button')));
    await tester.pumpAndSettle();
  }

  // CP-MOB-RAT-010
  testWidgets('propina FREE manda mode FREE y amount, sin percentage',
      (tester) async {
    stubConfig();
    when(
      () => dio.post<Map<String, dynamic>>(
        '/payments/pay-uuid-1/tip',
        data: any(named: 'data'),
      ),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: '/payments/pay-uuid-1/tip'),
        data: {
          'referenceId': 'tip-uuid-1',
          'mode': 'FREE',
          'amount': 5000,
          'currencyCode': 'PYG',
          'createdAt': '2026-08-08T10:00:00.000Z',
        },
      ),
    );

    await _pumpScreen(tester, dio);
    await submitFree(tester, '5000');

    expect(find.text('¡Gracias! Propina enviada'), findsOneWidget);
    final sent = verify(
      () => dio.post<Map<String, dynamic>>(
        '/payments/pay-uuid-1/tip',
        data: captureAny(named: 'data'),
      ),
    ).captured.single as Map<String, dynamic>;
    expect(sent['mode'], 'FREE');
    expect(sent['amount'], 5000);
    expect(sent.containsKey('percentage'), false);
  });

  // CP-MOB-RAT-011
  testWidgets(
      'sin elegir porcentaje ni monto el botón enviar está deshabilitado',
      (tester) async {
    stubConfig();
    await _pumpScreen(tester, dio);
    await openDialog(tester);

    final submit = tester.widget<TextButton>(
      find.byKey(const Key('tip_dialog_submit_button')),
    );
    expect(submit.onPressed, isNull);
  });

  // CP-MOB-RAT-012: 409 explicado (ya tiene propina)
  testWidgets('409 muestra el mensaje explicado del backend', (tester) async {
    stubConfig();
    when(
      () => dio.post<Map<String, dynamic>>(
        '/payments/pay-uuid-1/tip',
        data: any(named: 'data'),
      ),
    ).thenThrow(_http(409, 'Este pago ya tiene una propina'));

    await _pumpScreen(tester, dio);
    await submitFree(tester, '5000');

    expect(find.text('Este pago ya tiene una propina'), findsOneWidget);
  });

  // CP-MOB-RAT-013: 400 con detalle por campo (DEF-MOB-002)
  testWidgets('400 muestra el detalle por campo', (tester) async {
    stubConfig();
    when(
      () => dio.post<Map<String, dynamic>>(
        '/payments/pay-uuid-1/tip',
        data: any(named: 'data'),
      ),
    ).thenThrow(
      _http(
        400,
        'Múltiples errores de validación',
        errors: ['amount must be a positive number'],
      ),
    );

    await _pumpScreen(tester, dio);
    await submitFree(tester, '5000');

    expect(find.text('amount must be a positive number'), findsOneWidget);
    expect(find.text('Múltiples errores de validación'), findsNothing);
  });

  // CP-MOB-RAT-014: sin red al enviar
  testWidgets('sin red al enviar muestra el error genérico de propina',
      (tester) async {
    stubConfig();
    when(
      () => dio.post<Map<String, dynamic>>(
        '/payments/pay-uuid-1/tip',
        data: any(named: 'data'),
      ),
    ).thenThrow(_noNetwork);

    await _pumpScreen(tester, dio);
    await submitFree(tester, '5000');

    expect(
      find.text('No se pudo enviar la propina — intentá de nuevo'),
      findsOneWidget,
    );
  });

  // CP-MOB-RAT-015/016: la config falla (DEF-MOB-003)
  const genericTipError = 'No se pudo enviar la propina — intentá de nuevo';
  final configFailures = <String, (DioException, String)>{
    'sin red': (_noNetwork, genericTipError),
    '403': (
      _http(403, 'No tenés permiso para ver la configuración'),
      'No tenés permiso para ver la configuración'
    ),
    '404': (
      _http(404, 'Configuración de propinas no encontrada'),
      'Configuración de propinas no encontrada'
    ),
  };
  for (final entry in configFailures.entries) {
    testWidgets(
        'si la config de propinas falla (${entry.key}) avisa y no abre el diálogo',
        (tester) async {
      when(() => dio.get<Map<String, dynamic>>('/tips/config'))
          .thenThrow(entry.value.$1);

      await _pumpScreen(tester, dio);
      await openDialog(tester);

      expect(find.byKey(const Key('tip_dialog_submit_button')), findsNothing);
      expect(tester.takeException(), isNull);
      expect(find.text(entry.value.$2), findsOneWidget);
    });
  }

  // DEF-MOB-007: la config de propinas manda sobre la UI.
  testWidgets('con propinas deshabilitadas no ofrece el botón de propina',
      (tester) async {
    // Arrange
    stubConfig(isEnabled: false);

    // Act
    await _pumpScreen(tester, dio);

    // Assert
    expect(find.byKey(const Key('payment_tip_button')), findsNothing);
  });

  testWidgets('con propina obligatoria avisa y el diálogo no se puede omitir',
      (tester) async {
    // Arrange
    stubConfig(isMandatory: true);
    await _pumpScreen(tester, dio);
    expect(
      find.byKey(const Key('payment_tip_mandatory_note')),
      findsOneWidget,
    );

    // Act
    await openDialog(tester);

    // Assert: sin "Cancelar", y tocar afuera / volver no lo cierra
    expect(find.byKey(const Key('tip_dialog_mandatory_note')), findsOneWidget);
    expect(find.byKey(const Key('tip_dialog_cancel_button')), findsNothing);
    await tester.tapAt(const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tip_dialog_submit_button')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('tip_dialog_submit_button')), findsOneWidget);
    final submit = tester.widget<TextButton>(
      find.byKey(const Key('tip_dialog_submit_button')),
    );
    expect(submit.onPressed, isNull);
  });

  testWidgets('con propina opcional el diálogo se puede cancelar',
      (tester) async {
    // Arrange
    stubConfig();
    await _pumpScreen(tester, dio);
    expect(find.byKey(const Key('payment_tip_mandatory_note')), findsNothing);

    // Act
    await openDialog(tester);
    expect(find.byKey(const Key('tip_dialog_mandatory_note')), findsNothing);
    await tester.tap(find.byKey(const Key('tip_dialog_cancel_button')));
    await tester.pumpAndSettle();

    // Assert
    expect(find.byKey(const Key('tip_dialog_submit_button')), findsNothing);
  });
}
