/// Qué se pudo reconocer de un `User-Agent`. La traducción queda en el widget.
typedef DeviceDescription = ({
  /// `true` si el pedido vino de una app (no de un navegador).
  bool isApp,
  String? browser,
  String? system,
});

/// Lee un `User-Agent` de forma aproximada, solo para que el usuario reconozca sus dispositivos.
/// Todo en `null`/`false` significa dispositivo desconocido.
DeviceDescription describeUserAgent(String? userAgent) {
  final ua = userAgent?.trim() ?? '';
  // Formato propio (ver `buildUserAgent`): `TekoApp/<versión> (<sistema> ...)`. El sistema se toma
  // solo de la primera palabra: la versión es texto libre del fabricante.
  final own = _ownFormat.firstMatch(ua);
  if (own != null) {
    final name = own.group(1)!;
    return (isApp: true, browser: null, system: _system(name) ?? name);
  }
  final system = _system(ua);
  // Otros clientes nativos: Dart (versiones anteriores de la app), okhttp y CFNetwork (iOS).
  final isApp = ua.startsWith('Dart/') ||
      ua.startsWith('okhttp/') ||
      ua.contains('CFNetwork/');
  return (isApp: isApp, browser: isApp ? null : _browser(ua), system: system);
}

final _ownFormat = RegExp(r'^TekoApp(?:/\S+)? \(([^\s;)]+)');

String? _system(String ua) {
  // El orden importa: iOS declara "like Mac OS X" y Android declara "Linux".
  if (ua.contains('iPad')) return 'iPadOS';
  if (ua.contains('iPhone') || ua.contains('iPod') || ua == 'iOS') {
    return 'iOS';
  }
  if (ua.contains('CFNetwork/') && ua.contains('Darwin/')) return 'iOS';
  if (ua.contains('Android') || ua.startsWith('okhttp/')) return 'Android';
  if (ua.contains('Windows')) return 'Windows';
  if (ua.contains('CrOS')) return 'ChromeOS';
  if (ua.contains('Mac OS X') || ua.contains('Macintosh')) return 'macOS';
  if (ua.contains('Linux')) return 'Linux';
  return null;
}

String? _browser(String ua) {
  // Casi todos declaran "Chrome" y "Safari": van primero los más específicos.
  const tokens = [
    ('Edg/', 'Edge'),
    ('EdgA/', 'Edge'),
    ('EdgiOS/', 'Edge'),
    ('OPR/', 'Opera'),
    ('SamsungBrowser/', 'Samsung Internet'),
    ('Firefox/', 'Firefox'),
    ('FxiOS/', 'Firefox'),
    ('CriOS/', 'Chrome'),
    ('Chrome/', 'Chrome'),
    ('Safari/', 'Safari'),
  ];
  for (final (token, name) in tokens) {
    if (ua.contains(token)) return name;
  }
  return null;
}
