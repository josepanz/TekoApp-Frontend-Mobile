// Suite: pantalla de verificación en dos pasos
// Casos: CP-MOB-AUTH-053..058 (ver test/qa/casos/CP-AUTH.md)
// Tipo: widget   Prioridad: P1
// Precondiciones: MfaRepository mockeado
// Trazabilidad: AUTH-1 MFA TOTP; specs/auth-and-session.md
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:tekoapp_mobile/features/auth/data/mfa_repository.dart';
import 'package:tekoapp_mobile/features/auth/models/mfa_failure.dart';
import 'package:tekoapp_mobile/features/auth/models/mfa_status.dart';
import 'package:tekoapp_mobile/features/auth/providers/authenticator_launcher_provider.dart';
import 'package:tekoapp_mobile/features/auth/providers/mfa_repository_provider.dart';
import 'package:tekoapp_mobile/features/auth/widgets/two_step_verification_screen.dart';
import 'package:tekoapp_mobile/l10n/app_localizations.dart';

class _MockMfaRepository extends Mock implements MfaRepository {}

const _disabled = MfaStatus(enabled: false, recoveryCodesRemaining: 0);
final _enabled = MfaStatus(
  enabled: true,
  enabledAt: DateTime.utc(2026, 12, 30),
  recoveryCodesRemaining: 1,
);
const _enrollment = MfaEnrollment(
  secret: 'JBSWY3DPEHPK3PXP',
  otpauthUri: 'otpauth://totp/TekoApp:a%40b.com?secret=JBSWY3DPEHPK3PXP',
);
const _codes = ['aaaaa-11111', 'bbbbb-22222'];

void main() {
  late _MockMfaRepository repository;
  late List<Uri> launched;
  late bool launchResult;
  String? clipboard;

  setUp(() {
    repository = _MockMfaRepository();
    launched = [];
    launchResult = true;
    clipboard = null;
  });

  void stubStatus(MfaStatus status) {
    when(() => repository.fetchStatus()).thenAnswer((_) async => status);
  }

  Future<void> pumpScreen(WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          clipboard = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          mfaRepositoryProvider.overrideWithValue(repository),
          authenticatorLauncherProvider.overrideWithValue((uri) async {
            launched.add(uri);
            return launchResult;
          }),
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
          home: TwoStepVerificationScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
  }

  PopScope popScope(WidgetTester tester) =>
      tester.widget(find.byWidgetPredicate((w) => w is PopScope));

  testWidgets(
      'activa: contraseña, QR, código y códigos que exigen confirmar que se '
      'guardaron', (tester) async {
    stubStatus(_disabled);
    when(() => repository.enroll(password: 'secreta'))
        .thenAnswer((_) async => _enrollment);
    when(() => repository.confirm(code: '123456'))
        .thenAnswer((_) async => _codes);
    await pumpScreen(tester);
    expect(find.text('Desactivada'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), 'secreta');
    await tap(tester, 'mfa_enable_button');
    expect(find.byType(QrImageView), findsOneWidget);
    expect(find.text(_enrollment.secret), findsOneWidget);

    await tap(tester, 'mfa_copy_secret_button');
    expect(clipboard, _enrollment.secret);
    await tap(tester, 'mfa_open_authenticator_button');
    expect(launched.single.toString(), _enrollment.otpauthUri);

    stubStatus(_enabled);
    await tester.enterText(find.byType(TextFormField), '123456');
    await tap(tester, 'mfa_confirm_button');

    expect(find.text(_codes.join('\n')), findsOneWidget);
    expect(popScope(tester).canPop, isFalse);
    await tap(tester, 'mfa_copy_codes_button');
    expect(clipboard, _codes.join('\n'));
    await tap(tester, 'mfa_codes_done_button');
    expect(find.text(_codes.join('\n')), findsOneWidget);

    await tap(tester, 'mfa_codes_saved_checkbox');
    await tap(tester, 'mfa_codes_done_button');

    expect(find.text('Activada'), findsOneWidget);
    expect(find.text('Te queda 1 código de recuperación.'), findsOneWidget);
    expect(popScope(tester).canPop, isTrue);
  });

  testWidgets('avisa si no hay app autenticadora', (tester) async {
    stubStatus(_disabled);
    when(() => repository.enroll(password: 'secreta'))
        .thenAnswer((_) async => _enrollment);
    launchResult = false;
    await pumpScreen(tester);
    await tester.enterText(find.byType(TextFormField), 'secreta');
    await tap(tester, 'mfa_enable_button');

    await tap(tester, 'mfa_open_authenticator_button');

    expect(
      find.textContaining('No encontramos una app autenticadora'),
      findsOneWidget,
    );
  });

  testWidgets('una contraseña incorrecta deja el formulario de activación',
      (tester) async {
    stubStatus(_disabled);
    when(() => repository.enroll(password: 'mala'))
        .thenThrow(const MfaInvalidCredentialsFailure());
    await pumpScreen(tester);

    await tester.enterText(find.byType(TextFormField), 'mala');
    await tap(tester, 'mfa_enable_button');

    expect(find.text('Contraseña incorrecta'), findsOneWidget);
    expect(find.byType(QrImageView), findsNothing);
  });

  testWidgets('si el alta venció al confirmar vuelve al inicio',
      (tester) async {
    stubStatus(_disabled);
    when(() => repository.enroll(password: 'secreta'))
        .thenAnswer((_) async => _enrollment);
    when(() => repository.confirm(code: '123456'))
        .thenThrow(const MfaNotPendingFailure());
    await pumpScreen(tester);
    await tester.enterText(find.byType(TextFormField), 'secreta');
    await tap(tester, 'mfa_enable_button');

    await tester.enterText(find.byType(TextFormField), '123456');
    await tap(tester, 'mfa_confirm_button');

    expect(find.byKey(const Key('mfa_enable_button')), findsOneWidget);
    expect(find.textContaining('Empezá de nuevo'), findsOneWidget);
  });

  testWidgets('desactiva con contraseña y código de recuperación',
      (tester) async {
    stubStatus(_enabled);
    when(
      () => repository.disable(
        password: 'secreta',
        recoveryCode: 'abcde-fgh23',
      ),
    ).thenAnswer((_) async {});
    await pumpScreen(tester);
    await tap(tester, 'mfa_disable_button');
    await tap(tester, 'mfa_disable_toggle_button');

    await tester.enterText(find.byType(TextFormField).at(0), 'secreta');
    await tester.enterText(find.byType(TextFormField).at(1), 'abcde-fgh23');
    stubStatus(_disabled);
    await tap(tester, 'mfa_disable_confirm_button');

    expect(find.text('Desactivada'), findsOneWidget);
    expect(find.textContaining('desactivada'), findsOneWidget);
  });

  testWidgets('el bloqueo por intentos informa cuánto esperar', (tester) async {
    stubStatus(_enabled);
    when(() => repository.disable(password: 'secreta', code: '123456'))
        .thenThrow(
      const MfaTooManyAttemptsFailure(retryAfter: Duration(minutes: 15)),
    );
    await pumpScreen(tester);
    await tap(tester, 'mfa_disable_button');

    await tester.enterText(find.byType(TextFormField).at(0), 'secreta');
    await tester.enterText(find.byType(TextFormField).at(1), '123456');
    await tap(tester, 'mfa_disable_confirm_button');

    expect(find.textContaining('15 minutos'), findsOneWidget);
  });

  testWidgets('genera códigos nuevos con el código de la app', (tester) async {
    stubStatus(_enabled);
    when(() => repository.regenerateRecoveryCodes(code: '654321'))
        .thenAnswer((_) async => _codes);
    await pumpScreen(tester);
    await tap(tester, 'mfa_regenerate_button');

    await tester.enterText(find.byType(TextFormField), '654321');
    await tap(tester, 'mfa_regenerate_confirm_button');

    expect(find.text(_codes.join('\n')), findsOneWidget);
  });

  testWidgets('si no se puede leer el estado ofrece reintentar',
      (tester) async {
    when(() => repository.fetchStatus())
        .thenAnswer((_) async => throw const MfaServiceFailure());
    await pumpScreen(tester);
    expect(find.textContaining('No pudimos consultar'), findsOneWidget);

    stubStatus(_disabled);
    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text('Desactivada'), findsOneWidget);
  });
}
