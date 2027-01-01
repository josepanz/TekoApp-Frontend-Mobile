// Suite: pantalla de sesiones activas
// Casos: CP-MOB-AUTH-020..025 (ver test/qa/casos/CP-AUTH.md)
// Tipo: widget   Prioridad: P1
// Precondiciones: repositorios mockeados; sesión fija
// Trazabilidad: AUTH-1 sesiones por dispositivo; specs/auth-and-session.md

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/auth/session_provider.dart';
import 'package:tekoapp_mobile/core/auth/session_state.dart';
import 'package:tekoapp_mobile/core/auth/user_summary.dart';
import 'package:tekoapp_mobile/features/auth/data/auth_repository.dart';
import 'package:tekoapp_mobile/features/auth/data/sessions_repository.dart';
import 'package:tekoapp_mobile/features/auth/models/auth_session.dart';
import 'package:tekoapp_mobile/features/auth/models/session_failure.dart';
import 'package:tekoapp_mobile/features/auth/providers/auth_repository_provider.dart';
import 'package:tekoapp_mobile/features/auth/providers/sessions_repository_provider.dart';
import 'package:tekoapp_mobile/features/auth/widgets/sessions_screen.dart';
import 'package:tekoapp_mobile/l10n/app_localizations.dart';

import '../../../helpers/semantics_finders.dart';

class _MockSessionsRepository extends Mock implements SessionsRepository {}

class _MockAuthRepository extends Mock implements AuthRepository {}

class _FixedSessionNotifier extends SessionNotifier {
  @override
  SessionState build() => const SessionAuthenticated(
        UserSummary(
          referenceId: 'ref-1',
          email: 'ana@test.com',
          firstName: 'Ana',
          lastName: 'Pérez',
        ),
      );
}

AuthSession _session(String id, {bool current = false, String? userAgent}) {
  final lastUsedAt = DateTime.now().subtract(const Duration(minutes: 5));
  return AuthSession(
    id: id,
    userAgent: userAgent,
    ip: current ? '10.0.0.1' : null,
    createdAt: lastUsedAt,
    lastUsedAt: lastUsedAt,
    expiresAt: lastUsedAt.add(const Duration(days: 30)),
    current: current,
  );
}

void main() {
  late _MockSessionsRepository repository;
  late _MockAuthRepository authRepository;

  setUp(() {
    repository = _MockSessionsRepository();
    authRepository = _MockAuthRepository();
    when(() => repository.fetchSessions()).thenAnswer(
      (_) async => [
        _session('s-1', current: true, userAgent: 'Dart/3.5 (dart:io)'),
        _session('s-2'),
      ],
    );
  });

  Future<void> pumpScreen(
    WidgetTester tester, {
    Locale locale = const Locale('es'),
    bool settle = true,
  }) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sessionsRepositoryProvider.overrideWithValue(repository),
          authRepositoryProvider.overrideWithValue(authRepository),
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
          home: const SessionsScreen(),
        ),
      ),
    );
    if (settle) await tester.pumpAndSettle();
  }

  Future<void> tapAndConfirm(WidgetTester tester, String key) async {
    await tester.tap(find.byKey(Key(key)));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sessions_dialog_confirm_button')));
    await tester.pumpAndSettle();
  }

  testWidgets('muestra dispositivo, IP, actividad y este dispositivo',
      (tester) async {
    final semantics = tester.ensureSemantics();
    await pumpScreen(tester);

    expect(find.text('App móvil'), findsOneWidget);
    expect(find.text('Dispositivo desconocido'), findsOneWidget);
    expect(find.text('IP: 10.0.0.1'), findsOneWidget);
    expect(find.text('Última actividad: hace 5 minutos'), findsNWidgets(2));
    expect(find.text('Este dispositivo'), findsOneWidget);
    expect(bySemanticsId('auth.sessions.close_others_button'), findsOne);
    semantics.dispose();
  });

  testWidgets('se traduce al inglés', (tester) async {
    await pumpScreen(tester, locale: const Locale('en'));

    expect(find.text('Active sessions'), findsOneWidget);
    expect(find.text('This device'), findsOneWidget);
    expect(find.text('Sign out other sessions'), findsOneWidget);
  });

  testWidgets('muestra un indicador mientras carga', (tester) async {
    final pending = Completer<List<AuthSession>>();
    when(() => repository.fetchSessions()).thenAnswer((_) => pending.future);

    await pumpScreen(tester, settle: false);
    await tester.pump();

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    pending.complete([]);
    await tester.pumpAndSettle();
    expect(find.text('No hay sesiones activas'), findsOneWidget);
    expect(
      find.byKey(const Key('sessions_close_others_button')),
      findsNothing,
    );
  });

  testWidgets('ante un error permite reintentar', (tester) async {
    var calls = 0;
    when(() => repository.fetchSessions()).thenAnswer((_) async {
      if (calls++ == 0) throw const SessionNoConnectionFailure();
      return [_session('s-1', current: true)];
    });

    await pumpScreen(tester);
    expect(find.textContaining('Sin conexión'), findsOneWidget);

    await tester.tap(find.text('Reintentar'));
    await tester.pumpAndSettle();

    expect(find.text('Este dispositivo'), findsOneWidget);
  });

  testWidgets('deslizar hacia abajo vuelve a pedir la lista', (tester) async {
    await pumpScreen(tester);

    await tester.fling(find.byType(ListView), const Offset(0, 400), 1000);
    await tester.pumpAndSettle();

    verify(() => repository.fetchSessions()).called(2);
  });

  testWidgets('cancelar el diálogo no cierra nada', (tester) async {
    await pumpScreen(tester);

    await tester.tap(find.byKey(const Key('session_close_button_s-2')));
    await tester.pumpAndSettle();
    expect(find.textContaining('en unos minutos'), findsOneWidget);
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();

    verifyNever(() => repository.revokeSession(any()));
  });

  testWidgets('cierra otra sesión y avisa que tarda unos minutos',
      (tester) async {
    when(() => repository.revokeSession('s-2')).thenAnswer((_) async {});
    await pumpScreen(tester);

    await tapAndConfirm(tester, 'session_close_button_s-2');

    verify(() => repository.revokeSession('s-2')).called(1);
    expect(
      find.text(
        'Sesión cerrada. El otro dispositivo se cierra en unos minutos.',
      ),
      findsOneWidget,
    );
    verifyNever(() => authRepository.revokeSession());
  });

  testWidgets('si la sesión ya no estaba activa lo avisa y recarga',
      (tester) async {
    when(() => repository.revokeSession('s-2'))
        .thenAnswer((_) async => throw const SessionNotFoundFailure());
    await pumpScreen(tester);

    await tapAndConfirm(tester, 'session_close_button_s-2');

    expect(find.text('Esa sesión ya no está activa'), findsOneWidget);
    verify(() => repository.fetchSessions()).called(2);
  });

  testWidgets('cerrar la sesión de este dispositivo usa el logout',
      (tester) async {
    when(() => authRepository.revokeSession()).thenAnswer((_) async {});
    when(() => authRepository.clearSession()).thenAnswer((_) async {});
    await pumpScreen(tester);

    await tapAndConfirm(tester, 'session_close_button_s-1');

    verifyInOrder([
      () => authRepository.revokeSession(),
      () => authRepository.clearSession(),
    ]);
    verifyNever(() => repository.revokeSession(any()));
  });

  testWidgets('cierra las demás sesiones y muestra cuántas', (tester) async {
    when(() => repository.revokeOtherSessions()).thenAnswer((_) async => 1);
    await pumpScreen(tester);

    await tapAndConfirm(tester, 'sessions_close_others_button');

    verify(() => repository.revokeOtherSessions()).called(1);
    expect(find.textContaining('Se cerró 1 sesión'), findsOneWidget);
  });

  testWidgets('con un token anterior sugiere volver a ingresar',
      (tester) async {
    when(() => repository.revokeOtherSessions())
        .thenAnswer((_) async => throw const CurrentSessionUnknownFailure());
    await pumpScreen(tester);

    await tapAndConfirm(tester, 'sessions_close_others_button');

    expect(find.textContaining('volvé a ingresar'), findsOneWidget);
  });
}
