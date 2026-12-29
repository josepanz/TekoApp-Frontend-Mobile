import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';
import 'package:tekoapp_mobile/core/api_client/api_client_provider.dart';
import 'package:tekoapp_mobile/core/mode/app_mode.dart';
import 'package:tekoapp_mobile/core/mode/app_mode_provider.dart';
import 'package:tekoapp_mobile/features/payments/widgets/payment_detail_screen.dart';
import 'package:tekoapp_mobile/features/payments/widgets/payment_history_screen.dart';
import 'package:tekoapp_mobile/l10n/app_localizations.dart';

class _MockDio extends Mock implements Dio {}

Future<void> _pumpScreen(
  WidgetTester tester,
  _MockDio dio, {
  AppMode mode = AppMode.client,
}) async {
  final router = GoRouter(
    initialLocation: '/pagos/historial',
    routes: [
      GoRoute(
        path: '/pagos/historial',
        builder: (context, state) => const PaymentHistoryScreen(),
      ),
      GoRoute(
        path: '/pagos/historial/:id',
        builder: (context, state) =>
            PaymentDetailScreen(paymentId: state.pathParameters['id']!),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(ApiClient(dio: dio)),
        appModeProvider.overrideWith((ref) => mode),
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

Map<String, dynamic> _paymentJson({
  String referenceId = 'pay-uuid-1',
  Map<String, dynamic>? tip,
}) =>
    {
      'id': 1,
      'referenceId': referenceId,
      'userId': 1,
      'professionalId': 2,
      'serviceId': 'svc-uuid-1',
      'amount': 100000.0,
      'currencyCode': 'PYG',
      'fee': 0.0,
      'tax': 0.0,
      'totalAmount': 100000.0,
      'status': 'COMPLETED',
      'paymentMethod': 'CREDIT_CARD',
      'paymentProvider': 'STRIPE',
      'transactionId': 'txn-1',
      'platformFee': 0.0,
      'isRecurring': false,
      'createdAt': '2026-08-08T10:00:00.000Z',
      'tip': tip,
    };

void main() {
  late _MockDio dio;

  setUp(() {
    dio = _MockDio();
    when(() => dio.interceptors).thenReturn(Interceptors());
  });

  void stubMyPayments(List<Map<String, dynamic>> payments) {
    when(() => dio.get<List<dynamic>>('/payments/me')).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: '/payments/me'),
        data: payments,
      ),
    );
  }

  testWidgets('lista los pagos propios con GET /payments/me (modo cliente)', (
    tester,
  ) async {
    // Arrange
    stubMyPayments([_paymentJson()]);

    // Act
    await _pumpScreen(tester, dio);

    // Assert
    verify(() => dio.get<List<dynamic>>('/payments/me')).called(1);
    expect(find.text('Monto: Gs. 100000'), findsOneWidget);
  });

  testWidgets('muestra el estado vacío cuando no hay pagos propios', (
    tester,
  ) async {
    // Arrange
    stubMyPayments([]);

    // Act
    await _pumpScreen(tester, dio);

    // Assert
    expect(find.text('Todavía no tenés pagos'), findsOneWidget);
  });

  testWidgets(
    'en modo profesional explica que los cobros no se listan y no pide pagos',
    (tester) async {
      // Act
      await _pumpScreen(tester, dio, mode: AppMode.professional);

      // Assert
      expect(
        find.text('El historial de cobros todavía no está disponible'),
        findsOneWidget,
      );
      verifyNever(() => dio.get<List<dynamic>>('/payments/me'));
    },
  );

  testWidgets('navega al detalle al tocar un pago', (tester) async {
    // Arrange
    stubMyPayments([_paymentJson()]);
    when(
      () => dio.get<Map<String, dynamic>>('/payments/pay-uuid-1'),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: '/payments/pay-uuid-1'),
        data: _paymentJson(),
      ),
    );

    // Act
    await _pumpScreen(tester, dio);
    await tester.tap(find.byKey(const Key('payment_item_pay-uuid-1')));
    await tester.pumpAndSettle();

    // Assert
    expect(find.byType(PaymentDetailScreen), findsOneWidget);
  });

  testWidgets('muestra el ícono de propina cuando el pago tiene una', (
    tester,
  ) async {
    // Arrange
    stubMyPayments([
      _paymentJson(
        tip: {
          'referenceId': 'tip-uuid-1',
          'mode': 'PERCENTAGE',
          'percentage': 10,
          'amount': 10000,
          'currencyCode': 'PYG',
          'createdAt': '2026-08-08T10:00:00.000Z',
        },
      ),
    ]);

    // Act
    await _pumpScreen(tester, dio);

    // Assert
    expect(find.byIcon(Icons.volunteer_activism_outlined), findsOneWidget);
  });
}
