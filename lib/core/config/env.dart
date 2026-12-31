/// Configuración de entorno — endpoints y flags.
///
/// Valores pasados en build time vía `--dart-define` (ej.
/// `flutter run --dart-define=API_BASE_URL=http://10.0.2.2:3000/tekoapp-backend/api`), nunca
/// hardcodeados para producción. El default acá apunta al backend local para desarrollo directo
/// contra el emulador Android (`10.0.2.2` es el alias del host desde el emulador; en iOS
/// Simulator y dispositivos físicos en la misma red, usar la IP LAN de la máquina que corre el
/// backend — ver README para el detalle por plataforma).
class Env {
  Env._();

  static const String apiBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'http://10.0.2.2:3000/tekoapp-backend/api',
  );

  /// Identificador público de la app, enviado en `X-Client-Id` en las rutas previas a la sesión
  /// (ver `core/auth/public_client_routes.dart`). No es un secreto: el backend lo admite si figura
  /// en su `PUBLIC_CLIENT_IDS`.
  static const String clientId = String.fromEnvironment(
    'CLIENT_ID',
    defaultValue: 'tekoapp-mobile',
  );

  /// Hostname de la página (ficticia) que aloja el widget de captcha dentro del WebView. Tiene que
  /// estar entre los hosts permitidos del sitio en guardian (ver `core/captcha/`).
  static const String captchaHost = String.fromEnvironment(
    'CAPTCHA_HOST',
    defaultValue: 'teko-app-frontend-web.vercel.app',
  );

  static const bool isProduction = bool.fromEnvironment('dart.vm.product');

  /// Ambiente de negocio (`dev`/`qa`/`prod`) — determina qué releases de GitHub considera el
  /// chequeo de actualización (`core/update/`, ver openspec/specs/app-version-update.md). Distinto
  /// de `isProduction`: ese es el flag de compilación de Dart (release vs. debug), no el ambiente.
  static const String environment = String.fromEnvironment(
    'APP_ENVIRONMENT',
    defaultValue: 'dev',
  );

  /// Origen del backend sin el prefijo `/tekoapp-backend/api` — `socket_io_client` conecta contra
  /// el namespace (`/locations`) directamente sobre el origen, no sobre la ruta REST.
  static String get socketOrigin {
    final uri = Uri.parse(apiBaseUrl);
    return '${uri.scheme}://${uri.authority}';
  }
}
