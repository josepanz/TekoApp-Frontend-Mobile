import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;

import '../config/env.dart';

/// Estado de conexión observable del socket de ubicación (ver M-03) — para que la UI pueda
/// mostrar "reconectando…" o un error en vez de dejar la ubicación muerta en silencio.
enum LocationsSocketConnectionState {
  connected,
  reconnecting,
  disconnected,
  error
}

/// Ubicación de un profesional recibida por el socket de `/locations` — payload de
/// `locationUpdated`, ver `LocationsGateway` en el backend.
class ProfessionalLocationUpdate {
  const ProfessionalLocationUpdate({
    required this.professionalReferenceId,
    required this.latitude,
    required this.longitude,
  });

  factory ProfessionalLocationUpdate.fromJson(Map<String, dynamic> json) {
    final location = json['location'] as Map<String, dynamic>;
    return ProfessionalLocationUpdate(
      professionalReferenceId: json['professionalReferenceId'] as String,
      latitude: (location['latitude'] as num).toDouble(),
      longitude: (location['longitude'] as num).toDouble(),
    );
  }

  /// `referenceId` (UUID) del profesional.
  final String professionalReferenceId;
  final double latitude;
  final double longitude;
}

/// Rechazo (`subscriptionError`) o retiro (`subscriptionRevoked`) de la sala exacta: el usuario no
/// es el profesional, ni admin, ni cliente con un servicio ACCEPTED/IN_PROGRESS con él.
class LocationsSubscriptionError {
  const LocationsSubscriptionError({
    required this.professionalReferenceId,
    required this.message,
  });

  factory LocationsSubscriptionError.fromJson(Map<String, dynamic> json) {
    return LocationsSubscriptionError(
      professionalReferenceId: json['professionalReferenceId']?.toString(),
      message: json['error']?.toString() ?? '',
    );
  }

  /// `referenceId` (UUID) del profesional.
  final String? professionalReferenceId;
  final String message;
}

/// Contrato del socket de `/locations` — interfaz propia (no exponer `socket_io_client` directo
/// fuera de `core/`) para que los tests inyecten un fake en vez de tocar red real, ver
/// `.agents/rules/test.md`.
abstract class LocationsSocketService {
  void connect(String accessToken);
  void disconnect();
  void emitUpdateLocation({
    required double latitude,
    required double longitude,
  });

  /// `locationUpdated`: posición APROXIMADA (~300 m) y solo de profesionales en línea. Para el
  /// mapa de cercanos; nunca es la coordenada exacta.
  Stream<ProfessionalLocationUpdate> get locationUpdates;

  /// Se une a la sala del profesional para recibir [exactLocationUpdates]. El backend lo autoriza
  /// solo para el propio profesional, admin o un cliente con servicio ACCEPTED/IN_PROGRESS con él;
  /// si no, llega [subscriptionErrors]. Se re-emite solo en cada reconexión (las salas se pierden
  /// al caerse el socket).
  void subscribeToProfessional(String professionalReferenceId);
  void unsubscribeFromProfessional(String professionalReferenceId);

  /// `exactLocationUpdated`: coordenada exacta, solo para suscripciones autorizadas.
  Stream<ProfessionalLocationUpdate> get exactLocationUpdates;

  /// `subscriptionError` / `subscriptionRevoked`: el backend rechazó o retiró una suscripción.
  Stream<LocationsSubscriptionError> get subscriptionErrors;

  /// `connected` tras un `connect()`/reconexión exitosa; `reconnecting` mientras el socket
  /// intenta recuperarse solo de una caída; `error` si agotó los reintentos (ver M-03);
  /// `disconnected` tras un `disconnect()` explícito.
  Stream<LocationsSocketConnectionState> get connectionState;
}

class SocketIoLocationsSocketService implements LocationsSocketService {
  SocketIoLocationsSocketService({
    Future<String?> Function()? tokenReader,
    Future<String?> Function()? tokenRefresher,
    DateTime Function()? now,
    this.maxConsecutiveFailures = 3,
  })  : _tokenReader = tokenReader,
        _tokenRefresher = tokenRefresher,
        _now = now ?? DateTime.now;

  final Future<String?> Function()? _tokenReader;

  /// Renueva el access token (mismo refresh que usa el cliente HTTP). Sin él, un token
  /// vencido deja el socket en `error`.
  final Future<String?> Function()? _tokenRefresher;
  final DateTime Function() _now;

  /// Ventana en la que se cuentan las renovaciones de sesión seguidas: más de
  /// [maxConsecutiveFailures] dentro de ella corta, para no entrar en un loop.
  static const _recoveryWindow = Duration(minutes: 1);
  static const _defaultRetryAfter = Duration(seconds: 3);

  /// Tope de fallos consecutivos de conexión antes de rendirse y pasar a `error` — sin esto,
  /// el socket (o un JWT vencido que nunca se puede renovar) reintentaría para siempre en
  /// silencio. Ver M-03.
  final int maxConsecutiveFailures;

  io.Socket? _socket;
  final _connectionStateController =
      StreamController<LocationsSocketConnectionState>.broadcast();
  final _locationController =
      StreamController<ProfessionalLocationUpdate>.broadcast();
  final _exactController =
      StreamController<ProfessionalLocationUpdate>.broadcast();
  final _subscriptionErrorController =
      StreamController<LocationsSubscriptionError>.broadcast();
  final _subscribedProfessionals = <String>{};
  String? _lastTokenUsed;
  bool _intentionalDisconnect = false;
  int _consecutiveFailures = 0;
  final _recoveries = <DateTime>[];
  bool _recovering = false;
  DateTime? _throttledUntil;
  ({double latitude, double longitude})? _lastSent;
  ({double latitude, double longitude})? _deferred;
  Timer? _deferredTimer;
  Timer? _heartbeat;

  /// El backend deja de considerar "en vivo" a quien no manda ubicación en 5 minutos, y el GPS
  /// puede no emitir si el profesional está quieto: se reenvía la última posición.
  static const _heartbeatInterval = Duration(seconds: 60);

  @override
  Stream<LocationsSocketConnectionState> get connectionState =>
      _connectionStateController.stream;

  @override
  void connect(String accessToken) {
    // Instancia única compartida por toda la app (ver `locationsSocketServiceProvider`) — más de
    // un feature puede querer "estar conectado" a la vez (un profesional emitiendo + el mismo
    // usuario mirando el mapa de cercanos en modo cliente); no tirar abajo una conexión ya viva
    // solo porque otro feature también llamó `connect()`.
    if ((_socket?.connected ?? false) || _recovering) return;
    _socket?.dispose();

    _intentionalDisconnect = false;
    _consecutiveFailures = 0;

    final socket = io.io(
      '${Env.socketOrigin}/locations',
      io.OptionBuilder()
          .setTransports(['websocket'])
          .setAuthFn(
            (callback) =>
                _resolveAuth(fallbackToken: accessToken, callback: callback),
          )
          .setReconnectionAttempts(maxConsecutiveFailures)
          .disableAutoConnect()
          .build(),
    );
    wireSocketForTesting(socket);
    socket.connect();
  }

  /// Registra los listeners de estado sobre [socket] y lo adopta como el socket activo — parte
  /// de `connect()`, extraído para que los tests puedan ejercitar la máquina de estados con un
  /// `io.Socket` real pero nunca conectado a red (ver `locations_socket_service_test.dart`).
  @visibleForTesting
  void wireSocketForTesting(io.Socket socket) {
    _intentionalDisconnect = false;
    _consecutiveFailures = 0;
    _recoveries.clear();
    _recovering = false;
    _socket = socket;

    socket.on('connect', (_) {
      _consecutiveFailures = 0;
      // Las salas del servidor no sobreviven a una caída del socket: re-suscribir todo.
      for (final id in _subscribedProfessionals) {
        socket.emit(
          'subscribeToProfessional',
          {'professionalReferenceId': id},
        );
      }
      _connectionStateController.add(LocationsSocketConnectionState.connected);
    });
    socket.on('locationUpdated', (data) {
      _locationController.add(
        ProfessionalLocationUpdate.fromJson(
          Map<String, dynamic>.from(data as Map),
        ),
      );
    });
    socket.on('exactLocationUpdated', (data) {
      _exactController.add(
        ProfessionalLocationUpdate.fromJson(
          Map<String, dynamic>.from(data as Map),
        ),
      );
    });
    socket.on('subscriptionError', (data) {
      _subscriptionErrorController.add(
        LocationsSubscriptionError.fromJson(
          Map<String, dynamic>.from(data as Map),
        ),
      );
    });
    socket.on('subscriptionRevoked', (data) {
      final revoked = LocationsSubscriptionError.fromJson(
        Map<String, dynamic>.from(data as Map),
      );
      _subscribedProfessionals.remove(revoked.professionalReferenceId);
      _subscriptionErrorController.add(revoked);
    });
    socket.on('locationUpdateError', (data) {
      final error = Map<String, dynamic>.from(data as Map);
      if (error['code'] != 'THROTTLED') return;
      final retryAfterMs = error['retryAfterMs'];
      final wait = retryAfterMs is num
          ? Duration(milliseconds: retryAfterMs.toInt())
          : _defaultRetryAfter;
      _throttledUntil = _now().add(wait);
      // La rechazada no llegó al backend: si no aparece una más nueva, se reenvía esa.
      _defer(_deferred ?? _lastSent, wait);
    });
    socket.on('sessionExpired', (_) => unawaited(_recoverSession(socket)));
    socket.on('connect_error', (error) {
      if (_isUnauthorized(error)) {
        unawaited(_onUnauthorized(socket));
        return;
      }
      _onConnectionFailure();
    });
    socket.on('disconnect', (reason) {
      if (_intentionalDisconnect || _recovering) return;
      // Tras una desconexión iniciada por el servidor la librería no reintenta sola.
      if (reason == 'io server disconnect') {
        unawaited(_recoverSession(socket));
        return;
      }
      _onConnectionFailure();
    });
  }

  /// El middleware del gateway rechaza un JWT inválido/vencido con `connect_error` y mensaje
  /// `unauthorized` (antes conectaba y desconectaba después). `error` puede ser el mensaje
  /// (`String`) o un objeto con `message`.
  bool _isUnauthorized(Object? error) {
    final message = error is Map ? error['message'] : error;
    return '$message'.contains('unauthorized');
  }

  /// Reintentar con el MISMO token inválido es inútil: si el guardado ya cambió (lo renovó el
  /// cliente HTTP) se reconecta con ese; si no, se renueva con [_recoverSession].
  Future<void> _onUnauthorized(io.Socket socket) async {
    if (_intentionalDisconnect || _recovering) return;
    final stored = await _tokenReader?.call();
    if (_intentionalDisconnect || !identical(_socket, socket)) return;
    if (stored != null && stored != _lastTokenUsed) {
      _connectionStateController
          .add(LocationsSocketConnectionState.reconnecting);
      socket.connect();
      return;
    }
    if (_tokenRefresher == null) {
      _giveUp();
      return;
    }
    await _recoverSession(socket);
  }

  /// Sesión del socket vencida o cortada por el servidor: renueva el token y reconecta (la auth
  /// se vuelve a resolver en cada conexión). Si no se puede renovar, queda desconectado; la sesión
  /// vence como en el resto de la app.
  Future<void> _recoverSession(io.Socket socket) async {
    if (_intentionalDisconnect || _recovering) return;
    final now = _now();
    _recoveries.removeWhere((at) => now.difference(at) >= _recoveryWindow);
    if (_recoveries.length >= maxConsecutiveFailures) {
      _giveUp();
      return;
    }
    _recoveries.add(now);
    _recovering = true;
    _connectionStateController.add(LocationsSocketConnectionState.reconnecting);

    String? token;
    try {
      token = await _tokenRefresher?.call();
    } on Object {
      token = null;
    }
    if (_intentionalDisconnect || !identical(_socket, socket)) return;
    if (token == null) {
      _giveUp();
      return;
    }
    if (socket.connected) socket.disconnect();
    _recovering = false;
    socket.connect();
  }

  void _giveUp() {
    _connectionStateController.add(LocationsSocketConnectionState.error);
    disconnect();
  }

  /// Expone [_resolveAuth] para tests — el resto de la clase no necesita llamarlo directo.
  @visibleForTesting
  void resolveAuthForTesting({
    required String fallbackToken,
    required void Function(Map<String, dynamic> auth) callback,
  }) =>
      _resolveAuth(fallbackToken: fallbackToken, callback: callback);

  /// El socket.io-client subyacente ya reintenta solo (con backoff propio) mientras
  /// `reconnection` esté habilitado (default) — acá solo reflejamos ese proceso en
  /// [connectionState] y le ponemos un tope duro, porque la librería por default reintenta
  /// infinito y un JWT vencido que nunca se puede renovar nunca daría `reconnect_failed`.
  void _onConnectionFailure() {
    if (_intentionalDisconnect) return;
    _consecutiveFailures++;
    if (_consecutiveFailures >= maxConsecutiveFailures) {
      _giveUp();
      return;
    }
    _connectionStateController.add(LocationsSocketConnectionState.reconnecting);
  }

  /// Se llama en cada intento de conexión (inicial y cada reconexión automática) — con
  /// [_tokenReader] configurado, pide un token fresco en vez de reusar uno que puede haber
  /// vencido a mitad de sesión.
  void _resolveAuth({
    required String fallbackToken,
    required void Function(Map<String, dynamic> auth) callback,
  }) {
    final reader = _tokenReader;
    if (reader == null) {
      _lastTokenUsed = fallbackToken;
      callback({'token': fallbackToken});
      return;
    }
    unawaited(
      reader().then((token) {
        if (token == null) {
          // Sin token no hay con qué reconectar — cortamos en vez de seguir reintentando.
          _connectionStateController.add(LocationsSocketConnectionState.error);
          disconnect();
          return;
        }
        _lastTokenUsed = token;
        callback({'token': token});
      }),
    );
  }

  @override
  void disconnect() {
    _intentionalDisconnect = true;
    _recovering = false;
    _clearDeferred();
    _heartbeat?.cancel();
    _heartbeat = null;
    _throttledUntil = null;
    _lastSent = null;
    _socket?.dispose();
    _socket = null;
    _connectionStateController.add(LocationsSocketConnectionState.disconnected);
  }

  @override
  void emitUpdateLocation({
    required double latitude,
    required double longitude,
  }) {
    if (_socket == null) return;
    final position = (latitude: latitude, longitude: longitude);
    final throttledUntil = _throttledUntil;
    final now = _now();
    if (throttledUntil != null && now.isBefore(throttledUntil)) {
      _defer(position, throttledUntil.difference(now));
      return;
    }
    _clearDeferred();
    _send(position);
  }

  /// Programa un único envío de [position] al vencer la ventana; una posición posterior la pisa.
  void _defer(({double latitude, double longitude})? position, Duration wait) {
    if (position == null) return;
    _clearDeferred();
    _deferred = position;
    _deferredTimer = Timer(wait, () {
      _deferred = null;
      _send(position);
    });
  }

  void _clearDeferred() {
    _deferredTimer?.cancel();
    _deferredTimer = null;
    _deferred = null;
  }

  void _send(({double latitude, double longitude}) position) {
    final socket = _socket;
    if (socket == null) return;
    _lastSent = position;
    _armHeartbeat();
    // Sin conexión la librería encola: solo interesa la posición más reciente.
    socket.sendBuffer.removeWhere(
      (packet) => ((packet as Map)['data'] as List).first == 'updateLocation',
    );
    socket.emit('updateLocation', {
      'location': {
        'latitude': position.latitude,
        'longitude': position.longitude,
      },
    });
  }

  void _armHeartbeat() {
    _heartbeat?.cancel();
    _heartbeat = Timer(_heartbeatInterval, _beat);
  }

  void _beat() {
    final last = _lastSent;
    final socket = _socket;
    if (last == null || socket == null) return;
    final throttledUntil = _throttledUntil;
    final throttled = throttledUntil != null && _now().isBefore(throttledUntil);
    // Dentro de la ventana THROTTLED ya hay un envío diferido programado.
    if (!socket.connected || throttled) {
      _armHeartbeat();
      return;
    }
    _send(last);
  }

  @override
  Stream<ProfessionalLocationUpdate> get locationUpdates =>
      _locationController.stream;

  @override
  Stream<ProfessionalLocationUpdate> get exactLocationUpdates =>
      _exactController.stream;

  @override
  Stream<LocationsSubscriptionError> get subscriptionErrors =>
      _subscriptionErrorController.stream;

  @override
  void subscribeToProfessional(String professionalReferenceId) {
    _subscribedProfessionals.add(professionalReferenceId);
    // Si todavía no conectó, el handler de `connect` la emite.
    final socket = _socket;
    if (socket != null && socket.connected) {
      socket.emit(
        'subscribeToProfessional',
        {'professionalReferenceId': professionalReferenceId},
      );
    }
  }

  @override
  void unsubscribeFromProfessional(String professionalReferenceId) {
    _subscribedProfessionals.remove(professionalReferenceId);
    final socket = _socket;
    if (socket != null && socket.connected) {
      socket.emit(
        'unsubscribeFromProfessional',
        {'professionalReferenceId': professionalReferenceId},
      );
    }
  }
}
