// Suite: servicio socket de ubicaciones (estado de conexión, reintentos, salas de ubicación exacta)
// Casos: CP-MOB-LOC-006..007, CP-MOB-LOC-009..015 (ver test/qa/casos/CP-LOC.md)
// Tipo: unitaria   Prioridad: P1
// Precondiciones: Socket.IO falso, sin red
// Trazabilidad: M8 tracking en vivo; M-03; exactLocationUpdated
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:tekoapp_mobile/core/realtime/locations_socket_service.dart';

/// Construye un `io.Socket` real pero nunca conectado a red — `disableAutoConnect()` evita que
/// el `Manager` intente abrir nada al construirlo, y como los tests nunca llaman a `.connect()`
/// sobre él, tampoco lo hace después. Los eventos se simulan a mano con `.emit(...)`, que solo
/// invoca los listeners registrados (sin tocar sockets/DNS reales).
class _MockSocket extends Mock implements io.Socket {}

const _uuid = '5f1c2b9e-1111-4222-8333-444455556666';

io.Socket buildDisconnectedSocket() => io.io(
      'http://127.0.0.1:0/locations',
      io.OptionBuilder().disableAutoConnect().build(),
    );

void main() {
  group('ProfessionalLocationUpdate.fromJson', () {
    test('parsea el payload de locationUpdated del backend', () {
      // Arrange
      final json = {
        'professionalReferenceId': _uuid,
        'location': {
          'latitude': -25.2637,
          'longitude': -57.5759,
          'timestamp': '2026-08-09T00:00:00.000Z',
        },
      };

      // Act
      final update = ProfessionalLocationUpdate.fromJson(json);

      // Assert
      expect(update.professionalReferenceId, _uuid);
      expect(update.latitude, -25.2637);
      expect(update.longitude, -57.5759);
    });
  });

  group('SocketIoLocationsSocketService — estado de conexión (M-03)', () {
    late SocketIoLocationsSocketService service;
    late io.Socket socket;

    setUp(() {
      service = SocketIoLocationsSocketService(maxConsecutiveFailures: 3);
      socket = buildDisconnectedSocket();
    });

    test('un disconnect dispara un intento de reconexión', () async {
      // Arrange
      service.wireSocketForTesting(socket);
      final states = <LocationsSocketConnectionState>[];
      final subscription = service.connectionState.listen(states.add);

      // Act — el socket ya estaba conectado y se cae por un blip de red.
      socket.emit('disconnect', 'transport close');
      await pumpEventQueue();

      // Assert
      expect(states, [LocationsSocketConnectionState.reconnecting]);
      await subscription.cancel();
    });

    test(
      'agotados los reintentos (maxConsecutiveFailures), el estado queda en error',
      () async {
        // Arrange
        service.wireSocketForTesting(socket);
        final states = <LocationsSocketConnectionState>[];
        final subscription = service.connectionState.listen(states.add);

        // Act — 3 fallos consecutivos de conexión, ninguno interrumpido por un connect exitoso.
        socket.emit('connect_error', 'timeout');
        socket.emit('connect_error', 'timeout');
        socket.emit('connect_error', 'timeout');
        await pumpEventQueue();

        // Assert — al 3er fallo se rinde: pasa a error y corta la conexión (M-03: "no
        // reintentes infinito").
        expect(states, [
          LocationsSocketConnectionState.reconnecting,
          LocationsSocketConnectionState.reconnecting,
          LocationsSocketConnectionState.error,
          LocationsSocketConnectionState.disconnected,
        ]);
        await subscription.cancel();
      },
    );

    test(
      'un connect exitoso entre medio resetea el conteo de fallos',
      () async {
        // Arrange
        service.wireSocketForTesting(socket);
        final states = <LocationsSocketConnectionState>[];
        final subscription = service.connectionState.listen(states.add);

        // Act
        socket.emit('connect_error', 'timeout');
        socket.emit('connect_error', 'timeout');
        socket.emit('connect');
        socket.emit('connect_error', 'timeout');
        socket.emit('connect_error', 'timeout');
        await pumpEventQueue();

        // Assert — nunca llegó a acumular 3 fallos SEGUIDOS, no debería haber error.
        expect(states, isNot(contains(LocationsSocketConnectionState.error)));
        await subscription.cancel();
      },
    );

    test(
      'un disconnect después de llamar disconnect() no dispara reconexión',
      () async {
        // Arrange
        service.wireSocketForTesting(socket);
        final states = <LocationsSocketConnectionState>[];
        final subscription = service.connectionState.listen(states.add);

        // Act
        service.disconnect();
        await pumpEventQueue();

        // Assert
        expect(states, [LocationsSocketConnectionState.disconnected]);
        await subscription.cancel();
      },
    );

    test(
      'con tokenReader configurado, cada auth pide un token fresco',
      () async {
        // Arrange
        var callCount = 0;
        service = SocketIoLocationsSocketService(
          tokenReader: () async {
            callCount++;
            return 'fresh-token-$callCount';
          },
        );
        Map<String, dynamic>? received;

        // Act
        service.resolveAuthForTesting(
          fallbackToken: 'stale-token',
          callback: (auth) => received = auth,
        );
        await pumpEventQueue();

        // Assert
        expect(callCount, 1);
        expect(received, {'token': 'fresh-token-1'});
      },
    );

    test(
      'sin tokenReader, la auth usa el token con el que se llamó a connect()',
      () async {
        // Arrange
        Map<String, dynamic>? received;

        // Act
        service.resolveAuthForTesting(
          fallbackToken: 'stale-token',
          callback: (auth) => received = auth,
        );
        await pumpEventQueue();

        // Assert
        expect(received, {'token': 'stale-token'});
      },
    );

    test(
      'si el tokenReader no devuelve token, corta y pasa a error en vez de reintentar',
      () async {
        // Arrange
        service = SocketIoLocationsSocketService(tokenReader: () async => null);
        service.wireSocketForTesting(socket);
        final states = <LocationsSocketConnectionState>[];
        final subscription = service.connectionState.listen(states.add);
        var callbackInvoked = false;

        // Act
        service.resolveAuthForTesting(
          fallbackToken: 'stale-token',
          callback: (_) => callbackInvoked = true,
        );
        await pumpEventQueue();

        // Assert
        expect(callbackInvoked, isFalse);
        expect(states, [
          LocationsSocketConnectionState.error,
          LocationsSocketConnectionState.disconnected,
        ]);
        await subscription.cancel();
      },
    );
  });

  group('SocketIoLocationsSocketService — salas de ubicación exacta', () {
    late SocketIoLocationsSocketService service;
    late io.Socket socket;

    // Con el socket desconectado, `emit` queda en `sendBuffer` — permite observar lo emitido sin
    // red real.
    List<dynamic> buffered() => socket.sendBuffer
        .map((p) => (p as Map<dynamic, dynamic>)['data'] as List<dynamic>)
        .toList();

    const subscribeSeven = [
      'subscribeToProfessional',
      {'professionalReferenceId': _uuid},
    ];

    setUp(() {
      service = SocketIoLocationsSocketService();
      socket = buildDisconnectedSocket();
      service.wireSocketForTesting(socket);
    });

    test('suscribir antes de conectar emite al conectarse', () {
      service.subscribeToProfessional(_uuid);
      expect(buffered(), isEmpty);

      socket.emit('connect');

      expect(buffered(), [subscribeSeven]);
    });

    test('re-suscribe tras reconectar', () {
      service.subscribeToProfessional(_uuid);
      socket.emit('connect');
      socket.sendBuffer.clear();

      socket.emit('disconnect', 'transport close');
      socket.emit('connect');

      expect(buffered(), [subscribeSeven]);
    });

    test('unsubscribe saca al profesional de las re-suscripciones', () {
      service.subscribeToProfessional(_uuid);
      service.unsubscribeFromProfessional(_uuid);

      socket.emit('connect');

      expect(buffered(), isEmpty);
    });

    test('expone exactLocationUpdated y subscriptionError como streams',
        () async {
      final exact = <ProfessionalLocationUpdate>[];
      final errors = <LocationsSubscriptionError>[];
      service.exactLocationUpdates.listen(exact.add);
      service.subscriptionErrors.listen(errors.add);

      // `emit` de un socket cliente envía al servidor; para simular un evento ENTRANTE se usa
      // `onevent` (exige `connected`).
      socket.connected = true;
      socket.onevent({
        'data': [
          'exactLocationUpdated',
          {
            'professionalReferenceId': _uuid,
            'location': {'latitude': -25.1, 'longitude': -57.2},
          },
        ],
      });
      socket.onevent({
        'data': [
          'subscriptionError',
          {'professionalReferenceId': _uuid, 'error': 'forbidden'},
        ],
      });
      await pumpEventQueue();

      expect(exact.single.professionalReferenceId, _uuid);
      expect(exact.single.latitude, -25.1);
      expect(errors.single.professionalReferenceId, _uuid);
      expect(errors.single.message, 'forbidden');
    });
  });

  // CP-MOB-LOC-009: `connect_error: unauthorized` (token inválido en el middleware del gateway).
  group('SocketIoLocationsSocketService — connect_error unauthorized', () {
    late io.Socket socket;

    setUp(() {
      socket = buildDisconnectedSocket();
    });

    test(
        'con el mismo token inválido pasa a error y corta sin esperar reintentos',
        () async {
      final service = SocketIoLocationsSocketService(
        tokenReader: () async => 'tok-viejo',
        maxConsecutiveFailures: 3,
      );
      service.wireSocketForTesting(socket);
      service.resolveAuthForTesting(fallbackToken: 'x', callback: (_) {});
      await pumpEventQueue();
      final states = <LocationsSocketConnectionState>[];
      service.connectionState.listen(states.add);

      socket.emit('connect_error', 'unauthorized');
      await pumpEventQueue();

      expect(states, [
        LocationsSocketConnectionState.error,
        LocationsSocketConnectionState.disconnected,
      ]);
    });

    test('acepta el mensaje dentro de un objeto con `message`', () async {
      final service = SocketIoLocationsSocketService(
        tokenReader: () async => null,
      );
      service.wireSocketForTesting(socket);
      final states = <LocationsSocketConnectionState>[];
      service.connectionState.listen(states.add);

      socket.emit('connect_error', {'message': 'unauthorized'});
      await pumpEventQueue();

      expect(states.first, LocationsSocketConnectionState.error);
    });

    test('si el token se renovó, reintenta la conexión en vez de rendirse',
        () async {
      var token = 'tok-viejo';
      // Tope alto: el `socket.connect()` del reintento sale a la red de verdad y, según la
      // máquina, puede fallar enseguida y sumar otro `reconnecting` (fallo de red normal). Lo que
      // importa acá es que el `unauthorized` con token renovado reintenta en vez de cortar.
      final service = SocketIoLocationsSocketService(
        tokenReader: () async => token,
        maxConsecutiveFailures: 99,
      );
      service.wireSocketForTesting(socket);
      service.resolveAuthForTesting(fallbackToken: 'x', callback: (_) {});
      await pumpEventQueue();
      token = 'tok-nuevo';
      final states = <LocationsSocketConnectionState>[];
      service.connectionState.listen(states.add);

      socket.emit('connect_error', 'unauthorized');
      await pumpEventQueue();

      expect(states, isNotEmpty);
      expect(states.first, LocationsSocketConnectionState.reconnecting);
      expect(states, isNot(contains(LocationsSocketConnectionState.error)));
      service.disconnect();
    });

    test(
        'un connect_error que no es unauthorized sigue el conteo de reintentos',
        () async {
      final service = SocketIoLocationsSocketService(
        tokenReader: () async => 'tok',
        maxConsecutiveFailures: 3,
      );
      service.wireSocketForTesting(socket);
      final states = <LocationsSocketConnectionState>[];
      service.connectionState.listen(states.add);

      socket.emit('connect_error', 'timeout');
      await pumpEventQueue();

      expect(states, [LocationsSocketConnectionState.reconnecting]);
    });
  });

  group('SocketIoLocationsSocketService — sesión vencida y reconexión', () {
    late io.Socket socket;
    late int refreshCalls;
    late DateTime now;
    late List<LocationsSocketConnectionState> states;

    SocketIoLocationsSocketService build({
      Future<String?> Function()? refresher,
    }) {
      final service = SocketIoLocationsSocketService(
        tokenReader: () async => 'tok',
        tokenRefresher: () {
          refreshCalls++;
          return refresher?.call() ?? Future.value('tok-nuevo');
        },
        now: () => now,
        maxConsecutiveFailures: 3,
      );
      service.wireSocketForTesting(socket);
      service.connectionState.listen(states.add);
      addTearDown(service.disconnect);
      return service;
    }

    setUp(() {
      socket = buildDisconnectedSocket();
      refreshCalls = 0;
      now = DateTime(2026, 12, 28, 12);
      states = [];
    });

    test('ante sessionExpired refresca el token una sola vez y reconecta',
        () async {
      build();

      receive(socket, 'sessionExpired', <String, dynamic>{});
      socket.emit('disconnect', 'io server disconnect');
      await pumpEventQueue();

      expect(refreshCalls, 1);
      expect(states.first, LocationsSocketConnectionState.reconnecting);
      expect(states, isNot(contains(LocationsSocketConnectionState.error)));
    });

    test('ante una desconexión del servidor refresca y reconecta', () async {
      build();

      socket.emit('disconnect', 'io server disconnect');
      await pumpEventQueue();

      expect(refreshCalls, 1);
      expect(states.first, LocationsSocketConnectionState.reconnecting);
    });

    test('una caída de red no refresca el token', () async {
      build();

      socket.emit('disconnect', 'transport close');
      await pumpEventQueue();

      expect(refreshCalls, 0);
    });

    test('si el refresh falla queda desconectado y no reintenta', () async {
      build(refresher: () async => null);

      receive(socket, 'sessionExpired', <String, dynamic>{});
      await pumpEventQueue();
      socket.emit('disconnect', 'io server disconnect');
      await pumpEventQueue();

      expect(refreshCalls, 1);
      expect(states, [
        LocationsSocketConnectionState.reconnecting,
        LocationsSocketConnectionState.error,
        LocationsSocketConnectionState.disconnected,
      ]);
    });

    test('si el refresh lanza se trata como un refresh fallido', () async {
      build(refresher: () async => throw StateError('sin red'));

      socket.emit('disconnect', 'io server disconnect');
      await pumpEventQueue();

      expect(states.last, LocationsSocketConnectionState.disconnected);
    });

    test('corta si el servidor desconecta una y otra vez', () async {
      build();

      for (var i = 0; i < 4; i++) {
        socket.emit('disconnect', 'io server disconnect');
        await pumpEventQueue();
      }

      expect(refreshCalls, 3);
      expect(states.last, LocationsSocketConnectionState.disconnected);
    });

    test('vencimientos espaciados en el tiempo no agotan el tope', () async {
      build();

      for (var i = 0; i < 5; i++) {
        socket.emit('disconnect', 'io server disconnect');
        await pumpEventQueue();
        now = now.add(const Duration(minutes: 15));
      }

      expect(refreshCalls, 5);
      expect(states, isNot(contains(LocationsSocketConnectionState.error)));
    });

    test('unauthorized con el mismo token refresca antes de rendirse',
        () async {
      final service = build();
      service.resolveAuthForTesting(fallbackToken: 'x', callback: (_) {});
      await pumpEventQueue();

      socket.emit('connect_error', 'unauthorized');
      await pumpEventQueue();

      expect(refreshCalls, 1);
      expect(states.first, LocationsSocketConnectionState.reconnecting);
    });
  });

  group('SocketIoLocationsSocketService — salas revocadas y límite de envío',
      () {
    late SocketIoLocationsSocketService service;
    late io.Socket socket;
    late DateTime now;

    List<dynamic> buffered() => socket.sendBuffer
        .map((p) => (p as Map<dynamic, dynamic>)['data'] as List<dynamic>)
        .toList();

    void send(double latitude) =>
        service.emitUpdateLocation(latitude: latitude, longitude: -57);

    void reject(String code, [int? retryAfterMs]) {
      receive(socket, 'locationUpdateError', <String, dynamic>{
        'success': false,
        'error': 'no',
        'code': code,
        if (retryAfterMs != null) 'retryAfterMs': retryAfterMs,
      });
    }

    setUp(() {
      now = DateTime(2026, 12, 28, 12);
      service = SocketIoLocationsSocketService(now: () => now);
      socket = buildDisconnectedSocket();
      service.wireSocketForTesting(socket);
    });

    test('subscriptionRevoked avisa y no vuelve a suscribir', () async {
      final errors = <LocationsSubscriptionError>[];
      service.subscriptionErrors.listen(errors.add);
      service.subscribeToProfessional(_uuid);

      receive(socket, 'subscriptionRevoked', <String, dynamic>{
        'professionalReferenceId': _uuid,
        'error': 'revocada',
      });
      await pumpEventQueue();
      socket.emit('connect');

      expect(errors.single.professionalReferenceId, _uuid);
      expect(buffered(), isEmpty);
    });

    test('con THROTTLED no envía hasta que pase retryAfterMs', () {
      reject('THROTTLED', 2000);

      send(-25.1);
      now = now.add(const Duration(milliseconds: 1999));
      send(-25.2);
      expect(buffered(), isEmpty);

      now = now.add(const Duration(milliseconds: 1));
      send(-25.3);

      expect(buffered(), hasLength(1));
    });

    Map<String, dynamic> position(double latitude) => {
          'location': {'latitude': latitude, 'longitude': -57.0},
        };

    testWidgets('al vencer la ventana envía una sola vez la última descartada',
        (tester) async {
      reject('THROTTLED', 2000);
      send(-25.1);
      send(-25.2);

      await tester.pump(const Duration(milliseconds: 1999));
      expect(buffered(), isEmpty);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pump(const Duration(seconds: 10));

      expect(buffered(), [
        ['updateLocation', position(-25.2)],
      ]);
      service.disconnect();
    });

    testWidgets('reenvía la posición que el servidor rechazó si no hay otra',
        (tester) async {
      send(-25.1);
      socket.sendBuffer.clear();

      reject('THROTTLED', 2000);
      await tester.pump(const Duration(milliseconds: 2000));

      expect(buffered(), [
        ['updateLocation', position(-25.1)],
      ]);
      service.disconnect();
    });

    testWidgets('una posición nueva tras la ventana reemplaza a la diferida',
        (tester) async {
      reject('THROTTLED', 2000);
      send(-25.1);
      now = now.add(const Duration(seconds: 2));
      send(-25.2);
      socket.sendBuffer.clear();

      await tester.pump(const Duration(seconds: 3));

      expect(buffered(), isEmpty);
      service.disconnect();
    });

    testWidgets('disconnect cancela el envío diferido', (tester) async {
      reject('THROTTLED', 2000);
      send(-25.1);

      service.disconnect();
      await tester.pump(const Duration(seconds: 3));

      expect(buffered(), isEmpty);
    });

    test('los streams siguen entregando tras recrear el socket, sin duplicar',
        () async {
      final approximate = <ProfessionalLocationUpdate>[];
      final exact = <ProfessionalLocationUpdate>[];
      final errors = <LocationsSubscriptionError>[];
      service.locationUpdates.listen(approximate.add);
      service.exactLocationUpdates.listen(exact.add);
      service.subscriptionErrors.listen(errors.add);
      final recreated = buildDisconnectedSocket();

      service.wireSocketForTesting(recreated);
      final payload = <String, dynamic>{
        'professionalReferenceId': _uuid,
        'location': {'latitude': -25.1, 'longitude': -57.2},
      };
      receive(recreated, 'locationUpdated', payload);
      receive(recreated, 'exactLocationUpdated', payload);
      receive(recreated, 'subscriptionError', <String, dynamic>{
        'professionalReferenceId': _uuid,
        'error': 'no',
      });
      await pumpEventQueue();

      expect(approximate, hasLength(1));
      expect(exact, hasLength(1));
      expect(errors, hasLength(1));
    });

    test('otro código de error no frena el envío', () {
      reject('INVALID');

      send(-25.1);

      expect(buffered(), hasLength(1));
    });

    test('sin conexión solo conserva la última posición', () {
      send(-25.1);
      send(-25.2);

      expect(buffered(), [
        [
          'updateLocation',
          {
            'location': {'latitude': -25.2, 'longitude': -57.0},
          },
        ],
      ]);
    });
  });

  group('SocketIoLocationsSocketService — latido de ubicación', () {
    late SocketIoLocationsSocketService service;
    late _MockSocket socket;
    late DateTime now;
    late Map<String, void Function(dynamic)> handlers;

    int sent() =>
        verify(() => socket.emit('updateLocation', any<dynamic>())).callCount;
    void expectNothingSent() =>
        verifyNever(() => socket.emit('updateLocation', any<dynamic>()));
    void send() => service.emitUpdateLocation(latitude: -25.1, longitude: -57);

    setUp(() {
      now = DateTime(2026, 12, 28, 12);
      handlers = {};
      socket = _MockSocket();
      when(() => socket.connected).thenReturn(true);
      when(() => socket.sendBuffer).thenReturn([]);
      when(() => socket.on(any(), any())).thenAnswer((invocation) {
        handlers[invocation.positionalArguments[0] as String] =
            invocation.positionalArguments[1] as void Function(dynamic);
      });
      service = SocketIoLocationsSocketService(now: () => now);
      service.wireSocketForTesting(socket);
    });

    testWidgets('reenvía la última posición cada 60 s sin envíos',
        (tester) async {
      send();
      expect(sent(), 1);

      await tester.pump(const Duration(seconds: 59));
      expectNothingSent();
      await tester.pump(const Duration(seconds: 1));
      expect(sent(), 1);
      await tester.pump(const Duration(seconds: 60));
      expect(sent(), 1);
      service.disconnect();
    });

    testWidgets('un envío nuevo reinicia la cuenta', (tester) async {
      send();
      await tester.pump(const Duration(seconds: 40));
      send();
      expect(sent(), 2);

      await tester.pump(const Duration(seconds: 40));

      expectNothingSent();
      service.disconnect();
    });

    testWidgets('sin posición conocida no envía nada', (tester) async {
      await tester.pump(const Duration(minutes: 5));

      expectNothingSent();
    });

    testWidgets('sin conexión no envía y retoma al reconectar', (tester) async {
      send();
      expect(sent(), 1);
      when(() => socket.connected).thenReturn(false);

      await tester.pump(const Duration(minutes: 3));
      expectNothingSent();
      when(() => socket.connected).thenReturn(true);
      await tester.pump(const Duration(minutes: 1));

      expect(sent(), 1);
      service.disconnect();
    });

    testWidgets('respeta la ventana THROTTLED', (tester) async {
      send();
      expect(sent(), 1);
      handlers['locationUpdateError']!(<String, dynamic>{
        'code': 'THROTTLED',
        'retryAfterMs': 90000,
      });

      await tester.pump(const Duration(seconds: 60));
      expectNothingSent();
      now = now.add(const Duration(seconds: 90));
      await tester.pump(const Duration(seconds: 30));

      expect(sent(), 1);
      service.disconnect();
    });

    testWidgets('al desconectar (offline o dispose) se cancela',
        (tester) async {
      send();
      expect(sent(), 1);

      service.disconnect();
      await tester.pump(const Duration(minutes: 5));

      expectNothingSent();
    });
  });
}

/// Simula un evento ENTRANTE: `emit` de un socket cliente envía al servidor, así que se usa
/// `onevent` (exige `connected`).
void receive(io.Socket socket, String event, Object data) {
  socket.connected = true;
  socket.onevent({
    'data': [event, data],
  });
  socket.connected = false;
}
