// Suite: paso de verificación en dos pasos del login (normal y biométrico)
// Casos: CP-MOB-AUTH-048..052 (ver test/qa/casos/CP-AUTH.md)
// Tipo: widget   Prioridad: P0
// Precondiciones: AuthRepository y biometría mockeados; router real de login
// Trazabilidad: AUTH-1 MFA TOTP; specs/auth-and-session.md y biometric-login.md
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/auth/biometric_device_supported_provider.dart';
import 'package:tekoapp_mobile/core/auth/biometric_login_service.dart';
import 'package:tekoapp_mobile/core/auth/biometric_login_service_provider.dart';
import 'package:tekoapp_mobile/core/auth/user_summary.dart';
import 'package:tekoapp_mobile/features/auth/data/auth_repository.dart';
import 'package:tekoapp_mobile/features/auth/models/login_failure.dart';
import 'package:tekoapp_mobile/features/auth/models/login_result.dart';
import 'package:tekoapp_mobile/features/auth/providers/auth_repository_provider.dart';
import 'package:tekoapp_mobile/features/auth/widgets/login_screen.dart';
import 'package:tekoapp_mobile/features/auth/widgets/mfa_login_screen.dart';
import 'package:tekoapp_mobile/l10n/app_localizations.dart';

import '../../../helpers/fake_captcha.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockBiometricService extends Mock implements BiometricLoginService {}

const _user = UserSummary(
  referenceId: 'r1',
  email: 'a@b.com',
  firstName: 'Ana',
  lastName: 'Pérez',
);

const _challenge = LoginResult(success: false, mfaToken: 'tk');
const _opened = LoginResult(success: true, accessToken: 'at');

void main() {
  late _MockAuthRepository repository;
  late _MockBiometricService biometric;

  setUp(() {
    repository = _MockAuthRepository();
    biometric = _MockBiometricService();
    when(() => repository.readAccessToken()).thenAnswer((_) async => null);
    when(() => repository.fetchScope()).thenAnswer((_) async => _user);
    when(() => repository.hasBiometricCredentials())
        .thenAnswer((_) async => false);
    when(
      () => repository.saveBiometricCredentials(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => repository.login(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenAnswer((_) async => _challenge);
  });

  void stubMfa({LoginResult? result, Object? error}) {
    final stub = when(
      () => repository.loginWithMfa(
        mfaToken: any(named: 'mfaToken'),
        code: any(named: 'code'),
        recoveryCode: any(named: 'recoveryCode'),
      ),
    );
    if (error != null) {
      stub.thenThrow(error);
    } else {
      stub.thenAnswer((_) async => result!);
    }
  }

  Future<void> pumpApp(WidgetTester tester, {bool supported = false}) async {
    final router = GoRouter(
      initialLocation: '/login',
      routes: [
        GoRoute(path: '/', builder: (_, __) => const Text('home')),
        GoRoute(path: '/login', builder: (_, __) => const LoginScreen()),
        GoRoute(
          path: '/login/mfa',
          builder: (_, state) =>
              MfaLoginScreen(mfaToken: state.extra! as String),
        ),
      ],
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(repository),
          biometricLoginServiceProvider.overrideWithValue(biometric),
          biometricDeviceSupportedProvider
              .overrideWith((ref) async => supported),
          captchaConfigOverride(),
        ],
        child: MaterialApp.router(
          locale: const Locale('es'),
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> submitPassword(WidgetTester tester) async {
    await tester.enterText(find.byType(TextFormField).at(0), 'a@b.com');
    await tester.enterText(find.byType(TextFormField).at(1), 'secreta');
    await tester.tap(find.text('Ingresar'));
    await tester.pumpAndSettle();
  }

  Future<void> submitCode(WidgetTester tester, String value) async {
    await tester.enterText(find.byType(TextFormField).last, value);
    await tester.tap(find.byKey(const Key('mfa_login_submit_button')));
    await tester.pumpAndSettle();
  }

  testWidgets('con MFA pide el código y recién entonces entra', (tester) async {
    stubMfa(result: _opened);
    await pumpApp(tester);

    await submitPassword(tester);
    expect(find.byType(MfaLoginScreen), findsOneWidget);
    final field = tester.widget<TextField>(find.byType(TextField).last);
    expect(field.keyboardType, TextInputType.number);
    expect(field.autofillHints, [AutofillHints.oneTimeCode]);
    verifyNever(() => repository.fetchScope());

    await submitCode(tester, '123456');

    expect(find.text('home'), findsOneWidget);
    verify(
      () => repository.loginWithMfa(mfaToken: 'tk', code: '123456'),
    ).called(1);
  });

  testWidgets('no envía un código incompleto', (tester) async {
    await pumpApp(tester);
    await submitPassword(tester);

    await submitCode(tester, '123');

    expect(find.text('Ingresá los 6 dígitos'), findsOneWidget);
    verifyNever(
      () => repository.loginWithMfa(
        mfaToken: any(named: 'mfaToken'),
        code: any(named: 'code'),
        recoveryCode: any(named: 'recoveryCode'),
      ),
    );
  });

  testWidgets('permite ingresar con un código de recuperación', (tester) async {
    stubMfa(result: _opened);
    await pumpApp(tester);
    await submitPassword(tester);

    await tester.tap(find.byKey(const Key('mfa_login_toggle_button')));
    await tester.pumpAndSettle();
    await submitCode(tester, 'abcde-fgh23');

    verify(
      () => repository.loginWithMfa(
        mfaToken: 'tk',
        recoveryCode: 'abcde-fgh23',
      ),
    ).called(1);
    expect(find.text('home'), findsOneWidget);
  });

  final retryable = <(Object, String)>[
    (const MfaInvalidCodeFailure(), 'Código incorrecto. Probá de nuevo.'),
    (
      const AccountLockedFailure(retryAfter: Duration(minutes: 5)),
      'Acceso bloqueado temporalmente',
    ),
    (const NoConnectionFailure(), 'Sin conexión'),
  ];
  for (final (error, message) in retryable) {
    testWidgets('ante ${error.runtimeType} se queda en el paso del código',
        (tester) async {
      stubMfa(error: error);
      await pumpApp(tester);
      await submitPassword(tester);

      await submitCode(tester, '000000');

      expect(find.byType(MfaLoginScreen), findsOneWidget);
      expect(find.textContaining(message), findsOneWidget);
    });
  }

  testWidgets('si el desafío venció vuelve a pedir la contraseña',
      (tester) async {
    stubMfa(error: const MfaChallengeExpiredFailure());
    await pumpApp(tester);
    await submitPassword(tester);

    await submitCode(tester, '123456');

    expect(find.byType(MfaLoginScreen), findsNothing);
    expect(find.textContaining('Venció el tiempo'), findsOneWidget);
    final password = tester.widget<TextField>(find.byType(TextField).at(1));
    expect(password.controller!.text, isEmpty);
  });

  testWidgets('tras el MFA se puede activar el ingreso biométrico',
      (tester) async {
    stubMfa(result: _opened);
    await pumpApp(tester, supported: true);
    await submitPassword(tester);
    await submitCode(tester, '123456');

    await tester.tap(
      find.byKey(const Key('login_biometric_optin_accept_button')),
    );
    await tester.pumpAndSettle();

    verify(
      () => repository.saveBiometricCredentials(
        email: 'a@b.com',
        password: 'secreta',
      ),
    ).called(1);
    expect(find.text('home'), findsOneWidget);
  });

  testWidgets('el ingreso biométrico de una cuenta con MFA también pide código',
      (tester) async {
    when(() => repository.hasBiometricCredentials())
        .thenAnswer((_) async => true);
    when(() => repository.readBiometricCredentials()).thenAnswer(
      (_) async => (email: 'a@b.com', password: 'secreta'),
    );
    when(
      () => biometric.authenticate(
        localizedReason: any(named: 'localizedReason'),
      ),
    ).thenAnswer((_) async => true);
    stubMfa(result: _opened);
    await pumpApp(tester, supported: true);

    await tester.tap(find.byKey(const Key('login_biometric_button')));
    await tester.pumpAndSettle();
    expect(find.byType(MfaLoginScreen), findsOneWidget);
    await submitCode(tester, '123456');

    expect(find.text('home'), findsOneWidget);
    expect(
      find.byKey(const Key('login_biometric_optin_accept_button')),
      findsNothing,
    );
  });
}
