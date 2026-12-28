import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/auth/access_token_reader_provider.dart';
import '../../../core/location/current_location_provider.dart';
import '../../../core/realtime/locations_socket_service.dart';
import '../../professional_profile/providers/my_professional_profile_provider.dart';
import '../models/locations_failure.dart';
import 'locations_repository_provider.dart';
import 'locations_socket_provider.dart';

/// `true` = el profesional figura en línea pero la app no está emitiendo su ubicación (sin permiso,
/// sin token o el socket se rindió). La pantalla lo avisa y ofrece reintentar.
final locationEmissionStoppedProvider = StateProvider<bool>((ref) => false);

/// `true` = el profesional está online y emitiendo su ubicación en vivo (solo mientras la app está
/// en foreground — ver `openspec/decisions.md`, "Emisión de ubicación: alcance foreground-only").
/// El estado inicial refleja `ProfessionalProfile.isOnline` (lo que el backend ya sabe) y, si ya
/// está en línea, arranca la emisión.
class OnlineStatusController extends AsyncNotifier<bool> {
  StreamSubscription<DeviceLatLng>? _positionSubscription;
  StreamSubscription<LocationsSocketConnectionState>? _connectionSubscription;
  // Cacheado, nunca releído con `ref` desde `_stopEmitting` — ese método corre también desde
  // `ref.onDispose`, donde el container ya puede estar cerrado y un `ref.read` ahí explota.
  LocationsSocketService? _socket;

  /// Arranque en curso: evita que el switch y el arranque automático conecten dos veces.
  Future<void>? _starting;

  /// Cambia en cada corte; un arranque que quedó atrás lo detecta y abandona.
  int _generation = 0;

  @override
  Future<bool> build() async {
    ref.onDispose(_stopEmitting);
    final profile = await ref.watch(myProfessionalProfileProvider.future);
    final isOnline = profile?.isOnline ?? false;
    // Fuera de `build`: desde acá no se puede modificar otro provider.
    if (isOnline) unawaited(Future.microtask(retryEmission));
    return isOnline;
  }

  Future<void> setOnline(bool next) async {
    state = const AsyncLoading<bool>().copyWithPrevious(state);
    try {
      await ref.read(locationsRepositoryProvider).setOnlineStatus(next);
      _setStopped(false);
      if (next) {
        await _startEmitting();
      } else {
        _stopEmitting();
      }
      state = AsyncData(next);
    } catch (error, stackTrace) {
      _stopEmitting();
      state = AsyncError(error, stackTrace);
    }
  }

  /// Vuelve a intentar la emisión sin cambiar el estado en línea del backend.
  Future<void> retryEmission() async {
    _setStopped(false);
    try {
      await _startEmitting();
    } catch (_) {
      _stopEmitting();
      _setStopped(true);
    }
  }

  void _setStopped(bool stopped) =>
      ref.read(locationEmissionStoppedProvider.notifier).state = stopped;

  Future<void> _startEmitting() {
    if (_positionSubscription != null) return Future.value();
    final generation = _generation;
    return _starting ??= _connectAndEmit(generation).whenComplete(() {
      // Tras un corte `_starting` puede ser ya el de un arranque nuevo.
      if (generation == _generation) _starting = null;
    });
  }

  Future<void> _connectAndEmit(int generation) async {
    await ref.read(ensureLocationPermissionProvider)();

    final token = await ref.read(accessTokenReaderProvider)();
    if (generation != _generation) return;
    if (token == null) {
      throw const LocationsServiceUnavailableFailure();
    }

    final socket = ref.read(locationsSocketServiceProvider);
    _socket = socket;
    _connectionSubscription = socket.connectionState.listen((connection) {
      if (connection != LocationsSocketConnectionState.error) return;
      _stopEmitting();
      _setStopped(true);
    });
    socket.connect(token);

    final openStream = ref.read(devicePositionStreamProvider);
    _positionSubscription = openStream().listen((position) {
      socket.emitUpdateLocation(
        latitude: position.latitude,
        longitude: position.longitude,
      );
    });
  }

  void _stopEmitting() {
    _generation++;
    _starting = null;
    unawaited(_positionSubscription?.cancel());
    _positionSubscription = null;
    unawaited(_connectionSubscription?.cancel());
    _connectionSubscription = null;
    _socket?.disconnect();
    _socket = null;
  }
}

final onlineStatusControllerProvider =
    AsyncNotifierProvider<OnlineStatusController, bool>(
  OnlineStatusController.new,
);
