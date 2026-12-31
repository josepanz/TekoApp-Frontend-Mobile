import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

/// Abre el enlace `otpauth://` en la app autenticadora. Devuelve `false` si ninguna lo atiende.
/// Provider para poder reemplazarlo en tests.
final authenticatorLauncherProvider = Provider<Future<bool> Function(Uri)>(
  (ref) => (uri) async {
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  },
);
