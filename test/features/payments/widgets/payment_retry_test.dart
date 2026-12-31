// Suite: PaymentDetailScreen — reintento de pago tras FAILED/CANCELLED (W3).
// Casos: CP-MOB-PAY-019..021 (ver test/qa/casos/CP-PAY.md)
// Tipo: widget   Prioridad: P0
// Precondiciones: Dio mockeado, GoRouter mínimo con la ruta de pago.
// Trazabilidad: DEF-BE-055 (solo FAILED/CANCELLED permiten un pago nuevo).
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';
import 'package:tekoapp_mobile/core/api_client/api_client_provider.dart';
import 'package:tekoapp_mobile/features/payments/widgets/payment_detail_screen.dart';
import 'package:tekoapp_mobile/l10n/app_localizations.dart';

import '../../../helpers/fake_captcha.dart';

class _MockDio extends Mock implements Dio {}

Map<String, dynamic> _paymentJson(String status) => {
      'id': 1,
      'referenceId': 'pay-uuid-1',
      'userId': 1,
      'professionalId': 2,
      'serviceId': 'svc-uuid-1',
      'amount': 100000.0,
      'currencyCode': 'PYG',
      'fee': 0.0,
      'tax': 0.0,
      'totalAmount': 100000.0,
      'status': status,
      'paymentMethod': 'CREDIT_CARD',
      'paymentProvider': 'STRIPE',
      'transactionId': 'txn-1',
      'platformFee': 0.0,
      'isRecurring': false,
      'createdAt': '2026-08-08T10:00:00.000Z',
      'tip': null,
    };

Future<void> _pump(WidgetTester tester, _MockDio dio, String status) async {
  when(() => dio.get<Map<String, dynamic>>('/payments/pay-uuid-1')).thenAnswer(
    (_) async => Response(
      requestOptions: RequestOptions(path: '/payments/pay-uuid-1'),
      data: _paymentJson(status),
    ),
  );
  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => const PaymentDetailScreen(paymentId: 'pay-uuid-1'),
      ),
      GoRoute(
        path: '/pagos/pagar/:serviceId',
        builder: (_, state) =>
            Scaffold(body: Text('pagar ${state.pathParameters['serviceId']}')),
      ),
    ],
  );
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(ApiClient(dio: dio)),
        captchaConfigOverride(),
      ],
      child: MaterialApp.router(
        routerConfig: router,
        locale: const Locale('es'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  late _MockDio dio;

  setUp(() {
    dio = _MockDio();
    when(() => dio.interceptors).thenReturn(Interceptors());
  });

  for (final status in ['FAILED', 'CANCELLED']) {
    // CP-MOB-PAY-019/020
    testWidgets('un pago $status ofrece reintentar y abre la pantalla de pago',
        (tester) async {
      await _pump(tester, dio, status);

      expect(find.byKey(const Key('payment_retry_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('payment_retry_button')));
      await tester.pumpAndSettle();

      expect(find.text('pagar svc-uuid-1'), findsOneWidget);
    });
  }

  // CP-MOB-PAY-021
  for (final status in ['PENDING', 'COMPLETED']) {
    testWidgets('un pago $status no ofrece reintentar', (tester) async {
      await _pump(tester, dio, status);

      expect(find.byKey(const Key('payment_retry_button')), findsNothing);
    });
  }
}
