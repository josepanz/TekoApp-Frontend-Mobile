import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/features/auth/data/auth_repository.dart';
import 'package:tekoapp_mobile/features/auth/models/register_failure.dart';
import 'package:tekoapp_mobile/features/auth/providers/auth_repository_provider.dart';
import 'package:tekoapp_mobile/features/auth/providers/register_controller_provider.dart';
import 'package:tekoapp_mobile/features/auth/widgets/register_screen.dart';
import 'package:tekoapp_mobile/l10n/app_localizations.dart';

import '../../../helpers/fake_captcha.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

/// Fija el estado inicial de `registerControllerProvider` sin pegarle a ningún repositorio —
/// mismo patrón que `login_screen_test.dart`.
class _FixedRegisterController extends RegisterController {
  _FixedRegisterController({this.error, this.loading = false});

  final Object? error;
  final bool loading;

  @override
  FutureOr<void> build() {
    if (loading) {
      return Completer<void>().future;
    }
    if (error != null) {
      throw error!;
    }
    return null;
  }
}

Future<void> pumpRegisterScreen(
  WidgetTester tester, {
  Object? error,
  bool loading = false,
}) {
  return tester.pumpWidget(
    ProviderScope(
      overrides: [
        registerControllerProvider.overrideWith(
          () => _FixedRegisterController(error: error, loading: loading),
        ),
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
        home: RegisterScreen(),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'muestra errores de validación al enviar el formulario vacío',
    (tester) async {
      // Arrange
      await pumpRegisterScreen(tester);

      // Act
      final submitButton = find.text('Crear cuenta').last;
      await tester.ensureVisible(submitButton);
      await tester.tap(submitButton);
      await tester.pump();

      // Assert
      expect(find.text('Ingresá tu nombre'), findsOneWidget);
      expect(find.text('Ingresá tu apellido'), findsOneWidget);
      expect(find.text('Ingresá tu email'), findsOneWidget);
      expect(find.text('Ingresá tu teléfono'), findsOneWidget);
      expect(
        find.text('Debés aceptar los términos y condiciones'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'muestra el mensaje de sin conexión',
    (tester) async {
      // Arrange & Act
      await pumpRegisterScreen(
        tester,
        error: const RegisterNoConnectionFailure(),
      );

      // Assert
      expect(
        find.text('Sin conexión — revisá tu internet e intentá de nuevo'),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'deshabilita el formulario y muestra el spinner mientras carga',
    (tester) async {
      // Arrange & Act
      await pumpRegisterScreen(tester, loading: true);

      // Assert
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      final button = tester.widget<FilledButton>(find.byType(FilledButton));
      expect(button.onPressed, isNull);
    },
  );

  testWidgets(
    'tras el 202 pide revisar el correo y vuelve a login (CP-MOB-AUTH-030)',
    (tester) async {
      // Arrange
      final repository = _MockAuthRepository();
      when(
        () => repository.register(
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          email: any(named: 'email'),
          phoneNumber: any(named: 'phoneNumber'),
          password: any(named: 'password'),
          confirmPassword: any(named: 'confirmPassword'),
          acceptTerms: any(named: 'acceptTerms'),
        ),
      ).thenAnswer((_) async {});
      final router = GoRouter(
        initialLocation: '/register',
        routes: [
          GoRoute(
            path: '/register',
            builder: (_, __) => const RegisterScreen(),
          ),
          GoRoute(
            path: '/login',
            builder: (_, __) => const Scaffold(body: Text('login')),
          ),
        ],
      );
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authRepositoryProvider.overrideWithValue(repository),
            captchaConfigOverride(),
          ],
          child: MaterialApp.router(
            locale: const Locale('es'),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      final fields = find.byType(TextFormField);
      const values = [
        'Ana',
        'García',
        'ana@test.com',
        '0981234567',
        'S3cr3t!Pass',
        'S3cr3t!Pass',
      ];
      for (var i = 0; i < values.length; i++) {
        await tester.enterText(fields.at(i), values[i]);
      }
      await tester.ensureVisible(find.byType(Checkbox));
      await tester.tap(find.byType(Checkbox));

      // Act
      await tester.ensureVisible(find.byType(FilledButton));
      await tester.tap(find.byType(FilledButton));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));

      // Assert
      expect(
        find.text(
          'Revisá tu correo: tenés que confirmarlo antes de iniciar sesión.',
        ),
        findsOneWidget,
      );
      expect(find.text('login'), findsOneWidget);
      await tester.pumpAndSettle(const Duration(seconds: 5));
    },
  );
}
