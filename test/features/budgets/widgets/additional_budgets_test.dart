// Suite: presupuestos adicionales en el detalle del servicio y su armado (H-06).
// Casos: CP-MOB-BUD-104..106 (ver test/qa/casos/CP-BUD.md)
// Tipo: widget   Prioridad: P1
// Precondiciones: Dio mockeado con mocktail; modo cliente/profesional fijado en el provider.
// Trazabilidad: matriz S2 H-06; el monto solo cambia con lo que el cliente acepta.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';
import 'package:tekoapp_mobile/core/api_client/api_client_provider.dart';
import 'package:tekoapp_mobile/core/mode/app_mode.dart';
import 'package:tekoapp_mobile/core/mode/app_mode_provider.dart';
import 'package:tekoapp_mobile/features/budgets/widgets/additional_budgets.dart';
import 'package:tekoapp_mobile/features/services/models/service.dart';
import 'package:tekoapp_mobile/l10n/app_localizations.dart';

class _MockDio extends Mock implements Dio {}

Service _service() => Service.fromJson({
      'id': 1,
      'referenceId': 'service-1',
      'userId': 1,
      'professionalId': 2,
      'categoryId': 3,
      'serviceTypeId': 4,
      'title': 'Reparación de cañería',
      'description': 'Pierde agua',
      'status': 'IN_PROGRESS',
      'latitude': -25.2,
      'longitude': -57.5,
      'address': 'Av. España 1234',
      'isLocationApproximate': false,
      'images': <String>[],
      'isUrgent': false,
      'createdAt': '2026-08-08T10:00:00.000Z',
      'users': {
        'id': 10,
        'referenceId': 'client-1',
        'firstName': 'María',
        'lastName': 'López',
      },
      'professional': {
        'id': 2,
        'referenceId': 'prof-1',
        'user': {'firstName': 'Ana', 'lastName': 'Pérez'},
      },
    });

Map<String, dynamic> _line(
  String id,
  String description,
  int subtotal,
  String selectionType, [
  String? group,
]) =>
    {
      'referenceId': id,
      'itemType': 'LABOR',
      'description': description,
      'quantity': 1,
      'unitPrice': subtotal,
      'subtotal': subtotal,
      'selectionType': selectionType,
      'alternativeGroup': group,
      'isSelected': true,
    };

Map<String, dynamic> _additional(String status) => {
      'referenceId': 'add-1',
      'label': 'Trabajo encontrado',
      'totalPrice': 120000,
      'minTotalPrice': 120000,
      'maxTotalPrice': 210000,
      'isSelected': status == 'ACCEPTED',
      'kind': 'ADDITIONAL',
      'additionalStatus': status,
      'lineItems': [
        _line('base', 'Cambio de caño', 100000, 'REQUIRED'),
        _line('eco', 'Llave económica', 20000, 'ALTERNATIVE', 'llave'),
        _line('prem', 'Llave premium', 80000, 'ALTERNATIVE', 'llave'),
        _line('extra', 'Sellado extra', 30000, 'OPTIONAL'),
      ],
    };

Future<void> _pump(WidgetTester tester, _MockDio dio, AppMode mode) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        apiClientProvider.overrideWithValue(ApiClient(dio: dio)),
        appModeProvider.overrideWith((ref) => mode),
      ],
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
            child: AdditionalBudgetsSection(service: _service()),
          ),
        ),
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

  void stubList(List<Map<String, dynamic>> data) {
    when(
      () => dio
          .get<Map<String, dynamic>>('/services/service-1/additional-budgets'),
    ).thenAnswer(
      (_) async => Response(
        requestOptions: RequestOptions(path: ''),
        data: {'data': data},
      ),
    );
  }

  testWidgets(
    'el cliente acepta parcialmente: elige la alternativa y se mandan solo esas referencias',
    (tester) async {
      // Arrange
      stubList([_additional('PENDING')]);
      when(
        () => dio.post<Map<String, dynamic>>(
          '/services/service-1/additional-budgets/add-1/accept',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: ''),
          data: _additional('ACCEPTED'),
        ),
      );
      await _pump(tester, dio, AppMode.client);
      expect(find.text('Pendiente de respuesta'), findsOneWidget);
      expect(find.textContaining('El precio quedó fijado'), findsOneWidget);

      // Act
      await tester.tap(find.byKey(const Key('budget_selection_radio_prem')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('additional_budget_accept_add-1')));
      await tester.pumpAndSettle();

      // Assert
      verify(
        () => dio.post<Map<String, dynamic>>(
          '/services/service-1/additional-budgets/add-1/accept',
          data: {
            'selectedItemReferenceIds': ['prem'],
          },
        ),
      ).called(1);
    },
  );

  testWidgets(
    'un adicional aceptado muestra su estado y total con texto, sin acciones',
    (tester) async {
      // Arrange
      final accepted = _additional('ACCEPTED');
      accepted['totalPrice'] = 100000;
      for (final line in accepted['lineItems'] as List) {
        (line as Map)['isSelected'] = line['referenceId'] == 'base';
      }
      stubList([accepted]);

      // Act
      await _pump(tester, dio, AppMode.client);

      // Assert
      expect(find.text('Aceptado'), findsOneWidget);
      expect(find.text('Total aceptado: Gs. 100000'), findsOneWidget);
      expect(find.textContaining('No incluido'), findsNWidgets(3));
      expect(
        find.byKey(const Key('additional_budget_accept_add-1')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'en modo profesional ofrece enviar un adicional y no deja responder por el cliente',
    (tester) async {
      // Arrange
      stubList([_additional('PENDING')]);

      // Act
      await _pump(tester, dio, AppMode.professional);

      // Assert
      expect(
        find.byKey(const Key('additional_budget_send_button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const Key('additional_budget_accept_add-1')),
        findsNothing,
      );
    },
  );

  testWidgets(
    'el profesional arma y envía un adicional con el tipo de cada ítem',
    (tester) async {
      // Arrange
      when(
        () => dio.get<Map<String, dynamic>>(
          '/material-catalog',
          queryParameters: any(named: 'queryParameters'),
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: ''),
          data: {'data': <Map<String, dynamic>>[]},
        ),
      );
      when(
        () => dio.post<Map<String, dynamic>>(
          '/services/service-1/additional-budgets',
          data: any(named: 'data'),
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: ''),
          data: _additional('PENDING'),
        ),
      );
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
            home: AdditionalBudgetScreen(serviceId: 'service-1', categoryId: 3),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Act
      await tester.enterText(
        find.byWidgetPredicate(
          (w) =>
              w.key is ValueKey<String> &&
              (w.key! as ValueKey<String>).value.startsWith(
                    'line_item_description_',
                  ),
        ),
        'Cambio de caño',
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(
        find.byKey(const Key('additional_budget_submit_button')),
      );
      await tester
          .tap(find.byKey(const Key('additional_budget_submit_button')));
      await tester.pumpAndSettle();

      // Assert
      final body = verify(
        () => dio.post<Map<String, dynamic>>(
          '/services/service-1/additional-budgets',
          data: captureAny(named: 'data'),
        ),
      ).captured.single as Map<String, dynamic>;
      final item = (body['lineItems'] as List).single as Map<String, dynamic>;
      expect(item['description'], 'Cambio de caño');
      expect(item['selectionType'], 'REQUIRED');
      expect(body.containsKey('totalPrice'), isFalse);
    },
  );
}
