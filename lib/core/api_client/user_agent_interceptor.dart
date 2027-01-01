import 'dart:io';

import 'package:dio/dio.dart';
import 'package:package_info_plus/package_info_plus.dart';

/// `TekoApp/<versión> (<sistema> <versión del sistema>)`. El backend lo guarda al iniciar y al
/// renovar la sesión para nombrarla en "Sesiones activas" (ver `specs/auth-and-session.md`).
///
/// Sin modelo del equipo: haría falta otra dependencia.
String buildUserAgent({
  required String? appVersion,
  required String operatingSystem,
  required String operatingSystemVersion,
}) {
  final system = switch (operatingSystem) {
    'android' => 'Android',
    'ios' => 'iOS',
    _ => operatingSystem,
  };
  // Un header admite solo ASCII imprimible, y los paréntesis o `;` romperían el comentario.
  final systemVersion = operatingSystemVersion
      .replaceAll(RegExp(r'[^\x20-\x7E]|[();]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  final product = appVersion == null ? 'TekoApp' : 'TekoApp/$appVersion';
  return '$product (${'$system $systemVersion'.trim()})';
}

/// Manda el `User-Agent` de la app en cada request, en lugar del `Dart/x (dart:io)` por defecto.
class UserAgentInterceptor extends Interceptor {
  UserAgentInterceptor({Future<String> Function()? readAppVersion})
      : _readAppVersion = readAppVersion ?? _packageVersion;

  final Future<String> Function() _readAppVersion;

  /// Se arma una sola vez y lo comparten todas las requests.
  late final Future<String> _userAgent = _build();

  static Future<String> _packageVersion() async =>
      (await PackageInfo.fromPlatform()).version;

  Future<String> _build() async {
    String? appVersion;
    try {
      appVersion = await _readAppVersion();
    } catch (_) {
      // Sin canal de plataforma (tests): la versión es opcional y nunca bloquea un request.
    }
    return buildUserAgent(
      appVersion: appVersion,
      operatingSystem: Platform.operatingSystem,
      operatingSystemVersion: Platform.operatingSystemVersion,
    );
  }

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    options.headers['User-Agent'] = await _userAgent;
    handler.next(options);
  }
}
