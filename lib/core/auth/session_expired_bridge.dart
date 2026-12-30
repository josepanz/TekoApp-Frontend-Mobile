import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Puente entre `RefreshTokenInterceptor` (capa de red) y `SessionNotifier`: avisa que el backend
/// rechazó el refresh y la sesión ya no existe. Evita que el cliente HTTP dependa de la sesión,
/// que a su vez depende de él.
class SessionExpiredBridge {
  void Function()? onExpired;

  void notify() => onExpired?.call();
}

final sessionExpiredBridgeProvider = Provider<SessionExpiredBridge>(
  (ref) => SessionExpiredBridge(),
);
