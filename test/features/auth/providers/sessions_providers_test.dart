// Suite: providers de sesiones activas
// Casos: CP-MOB-AUTH-021..023 (ver test/qa/casos/CP-AUTH.md)
// Tipo: unitaria   Prioridad: P1
// Precondiciones: repositorio mockeado
// Trazabilidad: AUTH-1 sesiones por dispositivo

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/features/auth/data/sessions_repository.dart';
import 'package:tekoapp_mobile/features/auth/models/auth_session.dart';
import 'package:tekoapp_mobile/features/auth/models/session_failure.dart';
import 'package:tekoapp_mobile/features/auth/providers/revoke_other_sessions_controller_provider.dart';
import 'package:tekoapp_mobile/features/auth/providers/revoke_session_controller_provider.dart';
import 'package:tekoapp_mobile/features/auth/providers/sessions_provider.dart';
import 'package:tekoapp_mobile/features/auth/providers/sessions_repository_provider.dart';

class _MockSessionsRepository extends Mock implements SessionsRepository {}

void main() {
  late _MockSessionsRepository repository;
  late ProviderContainer container;

  setUp(() async {
    repository = _MockSessionsRepository();
    when(() => repository.fetchSessions())
        .thenAnswer((_) async => <AuthSession>[]);
    container = ProviderContainer(
      overrides: [sessionsRepositoryProvider.overrideWithValue(repository)],
    );
    addTearDown(container.dispose);
    // Mantiene viva la lista `autoDispose`, como la pantalla.
    container.listen(sessionsProvider, (_, __) {});
    await container.read(sessionsProvider.future);
  });

  Future<int> fetchCount() async {
    await container.read(sessionsProvider.future);
    return verify(() => repository.fetchSessions()).callCount;
  }

  test('cerrar una sesión vuelve a pedir la lista', () async {
    when(() => repository.revokeSession('s-2')).thenAnswer((_) async {});

    await container
        .read(revokeSessionControllerProvider.notifier)
        .submit('s-2');

    expect(container.read(revokeSessionControllerProvider).hasError, isFalse);
    expect(await fetchCount(), 2);
  });

  test('si ya no estaba activa informa el error y vuelve a pedir la lista',
      () async {
    when(() => repository.revokeSession('s-2'))
        .thenAnswer((_) async => throw const SessionNotFoundFailure());

    await container
        .read(revokeSessionControllerProvider.notifier)
        .submit('s-2');

    expect(
      container.read(revokeSessionControllerProvider).error,
      isA<SessionNotFoundFailure>(),
    );
    expect(await fetchCount(), 2);
  });

  test('otro error al cerrar no recarga la lista', () async {
    when(() => repository.revokeSession('s-2'))
        .thenAnswer((_) async => throw const SessionServiceFailure());

    await container
        .read(revokeSessionControllerProvider.notifier)
        .submit('s-2');

    expect(await fetchCount(), 1);
  });

  test('cerrar las demás guarda cuántas se cerraron y recarga', () async {
    when(() => repository.revokeOtherSessions()).thenAnswer((_) async => 2);

    await container
        .read(revokeOtherSessionsControllerProvider.notifier)
        .submit();

    expect(container.read(revokeOtherSessionsControllerProvider).value, 2);
    expect(await fetchCount(), 2);
  });

  test('si no se conoce la sesión actual informa el error sin recargar',
      () async {
    when(() => repository.revokeOtherSessions())
        .thenAnswer((_) async => throw const CurrentSessionUnknownFailure());

    await container
        .read(revokeOtherSessionsControllerProvider.notifier)
        .submit();

    expect(
      container.read(revokeOtherSessionsControllerProvider).error,
      isA<CurrentSessionUnknownFailure>(),
    );
    expect(await fetchCount(), 1);
  });
}
