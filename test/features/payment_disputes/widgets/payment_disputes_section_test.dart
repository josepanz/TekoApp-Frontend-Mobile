// Suite: PaymentDisputesSection — disputas de un pago para cliente y profesional.
// Casos: CP-MOB-DSP-010..021 (ver test/qa/casos/CP-DSP.md)
// Tipo: widget   Prioridad: P1
// Trazabilidad: DEF-MOB-006 (paridad con payment-disputes-section.tsx del portal web).

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';
import 'package:tekoapp_mobile/core/api_client/api_client_provider.dart';
import 'package:tekoapp_mobile/core/auth/session_provider.dart';
import 'package:tekoapp_mobile/core/auth/session_state.dart';
import 'package:tekoapp_mobile/core/auth/user_summary.dart';
import 'package:tekoapp_mobile/features/payment_disputes/widgets/payment_disputes_section.dart';
import 'package:tekoapp_mobile/features/payments/models/payment_status.dart';
import 'package:tekoapp_mobile/l10n/app_localizations.dart';

import '../data/payment_disputes_repository_test.dart' show disputeJson;

class _MockDio extends Mock implements Dio {}

class _FixedSessionNotifier extends SessionNotifier {
  @override
  SessionState build() => const SessionAuthenticated(
        UserSummary(
          referenceId: 'user-uuid-1',
          email: 'a@b.com',
          firstName: 'Ana',
          lastName: 'Pérez',
        ),
      );
}

const _listPath = '/payments/pay-uuid-1/disputes';

Future<void> _pump(
  WidgetTester tester,
  _MockDio dio, {
  PaymentStatus status = PaymentStatus.completed,
  Locale locale = const Locale('es'),
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(ApiClient(dio: dio)),
        sessionProvider.overrideWith(_FixedSessionNotifier.new),
      ],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            child: PaymentDisputesSection(
              paymentId: 'pay-uuid-1',
              paymentStatus: status,
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

DioException _http(int status, String message) => DioException(
      requestOptions: RequestOptions(path: '/x'),
      response: Response(
        requestOptions: RequestOptions(path: '/x'),
        statusCode: status,
        data: {
          'success': false,
          'error': {'code': status, 'message': message},
        },
      ),
    );

void main() {
  late _MockDio dio;

  setUp(() {
    dio = _MockDio();
    when(() => dio.interceptors).thenReturn(Interceptors());
  });

  void stubList(List<Map<String, dynamic>> disputes) {
    when(() => dio.get<Map<String, dynamic>>(_listPath)).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: _listPath),
        data: {'data': disputes},
      ),
    );
  }

  void stubOpenOk() {
    when(
      () => dio.post<Map<String, dynamic>>(_listPath, data: any(named: 'data')),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: _listPath),
        data: disputeJson(),
      ),
    );
  }

  Future<void> fillAndSubmit(WidgetTester tester, String text) async {
    await tester.tap(find.byKey(const Key('dispute_open_button')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('dispute_description_field')),
      text,
    );
    await tester.tap(find.byKey(const Key('dispute_submit_button')));
    await tester.pumpAndSettle();
  }

  // CP-MOB-DSP-010
  testWidgets(
      'muestra el estado vacío con el botón de abrir en un pago cobrado',
      (tester) async {
    stubList([]);

    await _pump(tester, dio);

    expect(find.text('No hay disputas sobre este pago'), findsOneWidget);
    expect(find.byKey(const Key('dispute_open_button')), findsOneWidget);
  });

  // CP-MOB-DSP-011
  testWidgets(
      'un pago no cobrado explica que no se puede disputar y no ofrece abrir',
      (tester) async {
    stubList([]);

    await _pump(tester, dio, status: PaymentStatus.pending);

    expect(
      find.text('Solo se puede disputar un pago ya cobrado.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('dispute_open_button')), findsNothing);
  });

  // CP-MOB-DSP-012
  testWidgets('muestra el estado de carga mientras trae las disputas',
      (tester) async {
    when(() => dio.get<Map<String, dynamic>>(_listPath)).thenAnswer(
      (_) => Future.delayed(
        const Duration(seconds: 1),
        () => Response(
          requestOptions: RequestOptions(path: _listPath),
          data: {'data': <Map<String, dynamic>>[]},
        ),
      ),
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          apiClientProvider.overrideWithValue(ApiClient(dio: dio)),
          sessionProvider.overrideWith(_FixedSessionNotifier.new),
        ],
        child: const MaterialApp(
          locale: Locale('es'),
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: PaymentDisputesSection(
              paymentId: 'pay-uuid-1',
              paymentStatus: PaymentStatus.completed,
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.pumpAndSettle();
  });

  // CP-MOB-DSP-013
  testWidgets('si falla la carga muestra el error y reintenta', (tester) async {
    when(() => dio.get<Map<String, dynamic>>(_listPath)).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: _listPath),
        type: DioExceptionType.connectionError,
      ),
    );
    await _pump(tester, dio);
    expect(
      find.text('No se pudieron cargar las disputas de este pago.'),
      findsOneWidget,
    );

    stubList([]);
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text('No hay disputas sobre este pago'), findsOneWidget);
  });

  // CP-MOB-DSP-014
  testWidgets(
      'lista la disputa propia OPEN con retirar y sin botón de abrir otra',
      (tester) async {
    stubList([disputeJson()]);

    await _pump(tester, dio);

    expect(find.text('Mala calidad del servicio'), findsOneWidget);
    expect(find.text('Abierta'), findsOneWidget);
    expect(find.text('El trabajo quedó mal terminado'), findsOneWidget);
    expect(
      find.byKey(const Key('dispute_withdraw_button_dsp-uuid-1')),
      findsOneWidget,
    );
    expect(find.byKey(const Key('dispute_open_button')), findsNothing);
  });

  // CP-MOB-DSP-015
  testWidgets('la contraparte (no quien la abrió) no puede retirar la disputa',
      (tester) async {
    final other = disputeJson()
      ..['openedBy'] = {
        'referenceId': 'otro-uuid',
        'firstName': 'Pedro',
        'lastName': 'Díaz',
      };
    stubList([other]);

    await _pump(tester, dio);

    expect(find.text('Abierta'), findsOneWidget);
    expect(
      find.byKey(const Key('dispute_withdraw_button_dsp-uuid-1')),
      findsNothing,
    );
  });

  // CP-MOB-DSP-016
  testWidgets('en revisión muestra quién la revisa y no permite retirar',
      (tester) async {
    stubList([disputeJson(status: 'UNDER_REVIEW')]);

    await _pump(tester, dio);

    expect(find.text('En revisión'), findsOneWidget);
    expect(find.text('En revisión por Luis Gómez'), findsOneWidget);
    expect(
      find.byKey(const Key('dispute_withdraw_button_dsp-uuid-1')),
      findsNothing,
    );
  });

  // CP-MOB-DSP-017
  testWidgets(
      'una disputa resuelta muestra resolución, reembolso y notas y permite abrir otra',
      (tester) async {
    stubList([
      disputeJson(
        status: 'RESOLVED',
        resolution: 'PARTIAL_REFUND',
        refundAmount: 25000,
      ),
    ]);

    await _pump(tester, dio);

    expect(find.text('Resuelta'), findsOneWidget);
    expect(find.text('Resolución: Reembolso parcial'), findsOneWidget);
    expect(find.text('Reembolso acordado: Gs. 25000'), findsOneWidget);
    expect(find.text('Se acordó el reembolso'), findsOneWidget);
    expect(find.byKey(const Key('dispute_open_button')), findsOneWidget);
  });

  // CP-MOB-DSP-018
  testWidgets(
      'abrir con descripción corta muestra el error y no llama al backend',
      (tester) async {
    stubList([]);
    await _pump(tester, dio);

    await fillAndSubmit(tester, 'corto');

    expect(find.text('Contanos con al menos 10 caracteres'), findsOneWidget);
    verifyNever(
      () => dio.post<Map<String, dynamic>>(_listPath, data: any(named: 'data')),
    );
  });

  // CP-MOB-DSP-019
  testWidgets('abrir una disputa manda motivo y descripción y avisa el éxito',
      (tester) async {
    stubList([]);
    stubOpenOk();
    await _pump(tester, dio);

    await fillAndSubmit(tester, 'El trabajo quedó mal terminado');

    final sent = verify(
      () => dio.post<Map<String, dynamic>>(
        _listPath,
        data: captureAny(named: 'data'),
      ),
    ).captured.single as Map<String, dynamic>;
    expect(sent['reason'], 'POOR_SERVICE_QUALITY');
    expect(sent['description'], 'El trabajo quedó mal terminado');
    expect(find.text('Disputa abierta.'), findsOneWidget);
  });

  // CP-MOB-DSP-020
  testWidgets(
      '409 al abrir muestra el mensaje del backend y recarga el historial',
      (tester) async {
    stubList([]);
    when(
      () => dio.post<Map<String, dynamic>>(_listPath, data: any(named: 'data')),
    ).thenThrow(_http(409, 'Ya hay una disputa abierta para este pago'));
    await _pump(tester, dio);

    await fillAndSubmit(tester, 'El trabajo quedó mal terminado');

    expect(
      find.text('Ya hay una disputa abierta para este pago'),
      findsOneWidget,
    );
    verify(() => dio.get<Map<String, dynamic>>(_listPath)).called(2);
  });

  // CP-MOB-DSP-021
  testWidgets('retirar pide confirmación y llama a withdraw', (tester) async {
    stubList([disputeJson()]);
    const withdrawPath = '$_listPath/dsp-uuid-1/withdraw';
    when(() => dio.post<Map<String, dynamic>>(withdrawPath)).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: withdrawPath),
        data: disputeJson(status: 'WITHDRAWN'),
      ),
    );
    await _pump(tester, dio);

    await tester.tap(
      find.byKey(const Key('dispute_withdraw_button_dsp-uuid-1')),
    );
    await tester.pumpAndSettle();
    expect(find.text('¿Retirar la disputa?'), findsOneWidget);
    await tester.tap(find.byKey(const Key('dispute_withdraw_confirm_button')));
    await tester.pumpAndSettle();

    verify(() => dio.post<Map<String, dynamic>>(withdrawPath)).called(1);
    expect(find.text('Disputa retirada.'), findsOneWidget);
  });

  // CP-MOB-DSP-022
  testWidgets('cancelar la confirmación no retira la disputa', (tester) async {
    stubList([disputeJson()]);
    await _pump(tester, dio);

    await tester.tap(
      find.byKey(const Key('dispute_withdraw_button_dsp-uuid-1')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Volver'));
    await tester.pumpAndSettle();

    verifyNever(
      () => dio.post<Map<String, dynamic>>('$_listPath/dsp-uuid-1/withdraw'),
    );
  });

  // CP-MOB-DSP-023
  testWidgets(
      '409 al retirar (el staff ya la tomó) muestra error genérico si no hay mensaje',
      (tester) async {
    stubList([disputeJson()]);
    when(
      () => dio.post<Map<String, dynamic>>('$_listPath/dsp-uuid-1/withdraw'),
    ).thenThrow(
      DioException(
        requestOptions: RequestOptions(path: '/x'),
        response: Response(
          requestOptions: RequestOptions(path: '/x'),
          statusCode: 409,
          data: {
            'success': false,
            'error': {'code': 409},
          },
        ),
      ),
    );
    await _pump(tester, dio);

    await tester.tap(
      find.byKey(const Key('dispute_withdraw_button_dsp-uuid-1')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('dispute_withdraw_confirm_button')));
    await tester.pumpAndSettle();

    expect(
      find.text('No se pudo completar la acción. Intentá de nuevo.'),
      findsOneWidget,
    );
  });

  // CP-MOB-DSP-024
  testWidgets('los textos salen en inglés con el locale en', (tester) async {
    stubList([disputeJson()]);

    await _pump(tester, dio, locale: const Locale('en'));

    expect(find.text('Disputes'), findsOneWidget);
    expect(find.text('Poor service quality'), findsOneWidget);
    expect(find.text('Open'), findsOneWidget);
    expect(find.text('Withdraw dispute'), findsOneWidget);
  });
}
