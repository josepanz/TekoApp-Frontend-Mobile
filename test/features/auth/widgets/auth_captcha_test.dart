// Suite: desafío de captcha al enviar login y registro
// Casos: CP-MOB-AUTH-035..040 (ver test/qa/casos/CP-AUTH.md)
// Tipo: widget   Prioridad: P0
// Precondiciones: repositorio, configuración y vista del captcha falsos (no se habla con guardian)
// Trazabilidad: AUTH-1 captcha; openspec/specs/auth-and-session.md
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/auth/biometric_device_supported_provider.dart';
import 'package:tekoapp_mobile/core/auth/biometric_login_service.dart';
import 'package:tekoapp_mobile/core/auth/biometric_login_service_provider.dart';
import 'package:tekoapp_mobile/core/captcha/captcha_config.dart';
import 'package:tekoapp_mobile/features/auth/data/auth_repository.dart';
import 'package:tekoapp_mobile/features/auth/models/login_failure.dart';
import 'package:tekoapp_mobile/features/auth/models/register_failure.dart';
import 'package:tekoapp_mobile/features/auth/providers/auth_repository_provider.dart';
import 'package:tekoapp_mobile/features/auth/providers/biometric_login_available_provider.dart';
import 'package:tekoapp_mobile/features/auth/widgets/login_screen.dart';
import 'package:tekoapp_mobile/features/auth/widgets/register_screen.dart';
import 'package:tekoapp_mobile/l10n/app_localizations.dart';

import '../../../helpers/fake_captcha.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockBiometricService extends Mock implements BiometricLoginService {}

const _required = 'Completá la verificación de seguridad e intentá de nuevo';
const _unavailable =
    'La verificación de seguridad no está disponible; probá en unos minutos';

void main() {
  late _MockAuthRepository repository;
  late FakeCaptchaView view;
  late List<String?> tokens;

  setUp(() {
    repository = _MockAuthRepository();
    view = FakeCaptchaView();
    tokens = [];
    when(() => repository.readAccessToken()).thenAnswer((_) async => null);
  });

  void stubLogin(LoginFailure failure) {
    when(
      () => repository.login(
        email: any(named: 'email'),
        password: any(named: 'password'),
        captchaToken: any(named: 'captchaToken'),
      ),
    ).thenAnswer((invocation) async {
      tokens.add(invocation.namedArguments[#captchaToken] as String?);
      throw failure;
    });
  }

  Future<void> pump(
    WidgetTester tester,
    Widget screen,
    CaptchaConfig config, {
    List<Override> extra = const [],
  }) {
    return tester.pumpWidget(
      ProviderScope(
        overrides: [
          authRepositoryProvider.overrideWithValue(repository),
          biometricDeviceSupportedProvider.overrideWith((ref) async => false),
          captchaConfigOverride(config),
          view.override,
          ...extra,
        ],
        child: MaterialApp(
          locale: const Locale('es'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: screen,
        ),
      ),
    );
  }

  Future<void> submitLogin(WidgetTester tester) async {
    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'ana@test.com');
    await tester.enterText(fields.at(1), 'S3cr3t!');
    await tester.tap(find.text('Ingresar'));
    await tester.pumpAndSettle();
  }

  Future<void> tapKey(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  testWidgets('con mode off envía sin desafío ni token', (tester) async {
    stubLogin(const InvalidCredentialsFailure());
    await pump(tester, const LoginScreen(), CaptchaConfig.off);

    await submitLogin(tester);

    expect(view.requests, isEmpty);
    expect(tokens, [null]);
  });

  testWidgets('con enforce resuelve el desafío y envía el token', (
    tester,
  ) async {
    stubLogin(const InvalidCredentialsFailure());
    await pump(tester, const LoginScreen(), enforcedCaptcha);

    await submitLogin(tester);
    expect(tokens, isEmpty);
    expect(view.requests.last.action, 'login');
    await tapKey(tester, 'fake_captcha_solve');

    expect(tokens, ['token-1']);
  });

  testWidgets('cancelar el desafío no envía nada y libera el formulario', (
    tester,
  ) async {
    stubLogin(const InvalidCredentialsFailure());
    await pump(tester, const LoginScreen(), enforcedCaptcha);

    await submitLogin(tester);
    await tapKey(tester, 'captcha_cancel_button');

    expect(tokens, isEmpty);
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNotNull);
  });

  testWidgets('CAPTCHA_REQUIRED reabre el desafío una sola vez con token nuevo',
      (tester) async {
    stubLogin(const CaptchaRequiredFailure());
    await pump(tester, const LoginScreen(), enforcedCaptcha);

    await submitLogin(tester);
    await tapKey(tester, 'fake_captcha_solve');

    // Reabierto: el aviso está en la hoja y en el formulario.
    expect(find.text(_required), findsNWidgets(2));
    await tapKey(tester, 'fake_captcha_solve');

    expect(tokens, ['token-1', 'token-2']);
    expect(find.byKey(const Key('fake_captcha_solve')), findsNothing);
    expect(find.text(_required), findsOneWidget);
  });

  testWidgets('CAPTCHA_UNAVAILABLE muestra el mensaje y no reabre', (
    tester,
  ) async {
    stubLogin(const CaptchaUnavailableFailure());
    await pump(tester, const LoginScreen(), enforcedCaptcha);

    await submitLogin(tester);
    await tapKey(tester, 'fake_captcha_solve');

    expect(find.text(_unavailable), findsOneWidget);
    expect(find.byKey(const Key('fake_captcha_solve')), findsNothing);
  });

  testWidgets('si el widget no carga en enforce, permite reintentar', (
    tester,
  ) async {
    stubLogin(const InvalidCredentialsFailure());
    await pump(tester, const LoginScreen(), enforcedCaptcha);

    await submitLogin(tester);
    await tapKey(tester, 'fake_captcha_fail');
    expect(find.text(_unavailable), findsOneWidget);

    await tapKey(tester, 'captcha_retry_button');
    await tapKey(tester, 'fake_captcha_solve');

    expect(tokens, ['token-1']);
  });

  testWidgets('si el widget no carga en shadow, envía sin token', (
    tester,
  ) async {
    stubLogin(const InvalidCredentialsFailure());
    await pump(tester, const LoginScreen(), shadowCaptcha);

    await submitLogin(tester);
    await tapKey(tester, 'fake_captcha_fail');

    expect(tokens, [null]);
  });

  testWidgets('el login biométrico también resuelve el captcha',
      (tester) async {
    final biometric = _MockBiometricService();
    when(
      () => biometric.authenticate(
        localizedReason: any(named: 'localizedReason'),
      ),
    ).thenAnswer((_) async => true);
    when(() => repository.readBiometricCredentials()).thenAnswer(
      (_) async => (email: 'a@b.com', password: 'pass'),
    );
    stubLogin(const InvalidCredentialsFailure());
    await pump(
      tester,
      const LoginScreen(),
      enforcedCaptcha,
      extra: [
        biometricLoginServiceProvider.overrideWithValue(biometric),
        biometricLoginAvailableProvider.overrideWith((ref) async => true),
      ],
    );
    await tester.pumpAndSettle();

    await tapKey(tester, 'login_biometric_button');
    await tapKey(tester, 'fake_captcha_solve');

    expect(tokens, ['token-1']);
  });

  testWidgets('el login biométrico reabre ante el 403 sin repetir la huella', (
    tester,
  ) async {
    final biometric = _MockBiometricService();
    when(
      () => biometric.authenticate(
        localizedReason: any(named: 'localizedReason'),
      ),
    ).thenAnswer((_) async => true);
    when(() => repository.readBiometricCredentials()).thenAnswer(
      (_) async => (email: 'a@b.com', password: 'pass'),
    );
    stubLogin(const CaptchaRequiredFailure());
    await pump(
      tester,
      const LoginScreen(),
      enforcedCaptcha,
      extra: [
        biometricLoginServiceProvider.overrideWithValue(biometric),
        biometricLoginAvailableProvider.overrideWith((ref) async => true),
      ],
    );
    await tester.pumpAndSettle();

    await tapKey(tester, 'login_biometric_button');
    await tapKey(tester, 'fake_captcha_solve');
    await tapKey(tester, 'fake_captcha_solve');

    expect(tokens, ['token-1', 'token-2']);
    expect(find.byKey(const Key('fake_captcha_solve')), findsNothing);
    verify(
      () => biometric.authenticate(
        localizedReason: any(named: 'localizedReason'),
      ),
    ).called(1);
  });

  testWidgets('el registro resuelve la acción register y reabre ante el 403', (
    tester,
  ) async {
    when(
      () => repository.register(
        firstName: any(named: 'firstName'),
        lastName: any(named: 'lastName'),
        email: any(named: 'email'),
        phoneNumber: any(named: 'phoneNumber'),
        password: any(named: 'password'),
        confirmPassword: any(named: 'confirmPassword'),
        acceptTerms: any(named: 'acceptTerms'),
        captchaToken: any(named: 'captchaToken'),
      ),
    ).thenAnswer((invocation) async {
      tokens.add(invocation.namedArguments[#captchaToken] as String?);
      throw const RegisterCaptchaRequiredFailure();
    });
    await pump(tester, const RegisterScreen(), enforcedCaptcha);
    const values = [
      'Ana',
      'García',
      'ana@test.com',
      '0981234567',
      'S3cr3t!Pass',
      'S3cr3t!Pass',
    ];
    for (var i = 0; i < values.length; i++) {
      await tester.enterText(find.byType(TextFormField).at(i), values[i]);
    }
    await tester.ensureVisible(find.byType(Checkbox));
    await tester.tap(find.byType(Checkbox));
    await tester.ensureVisible(find.byType(FilledButton));
    await tester.tap(find.byType(FilledButton));
    await tester.pumpAndSettle();

    expect(view.requests.last.action, 'register');
    await tapKey(tester, 'fake_captcha_solve');
    await tapKey(tester, 'fake_captcha_solve');

    expect(tokens, ['token-1', 'token-2']);
    expect(find.text(_required), findsOneWidget);
  });
}
