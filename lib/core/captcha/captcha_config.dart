/// Configuración del captcha que publica el backend (`GET /auth/captcha-config`) y resultado de
/// pedirlo. Ver `openspec/specs/auth-and-session.md`, "Captcha".
library;

/// Acciones de los formularios públicos; guardian firma el nombre dentro del token.
///
/// La app hoy solo tiene [login] y [register]; [reset] y [email] quedan para cuando tenga
/// recuperación de contraseña o reenvío de correos.
enum CaptchaAction { login, register, reset, email }

/// `off`: no se pide nada. `shadow`: se pide y el backend solo observa. `enforce`: se exige.
enum CaptchaMode { off, shadow, enforce }

class CaptchaConfig {
  const CaptchaConfig({
    required this.mode,
    this.siteKey,
    this.issuer,
    this.actions = const <String, Object?>{},
  });

  static const off = CaptchaConfig(mode: CaptchaMode.off);

  /// Cualquier forma inesperada equivale a `off`: el backend es quien exige el token.
  factory CaptchaConfig.fromJson(Object? json) {
    if (json is! Map) return off;
    final mode = switch (json['mode']) {
      'shadow' => CaptchaMode.shadow,
      'enforce' => CaptchaMode.enforce,
      _ => CaptchaMode.off,
    };
    final siteKey = json['siteKey'];
    final issuer = json['issuer'];
    final actions = json['actions'];
    return CaptchaConfig(
      mode: mode,
      siteKey: siteKey is String && siteKey.isNotEmpty ? siteKey : null,
      issuer: issuer is String ? _originOf(issuer) : null,
      actions: actions is Map
          ? actions.map((key, value) => MapEntry('$key', value))
          : const <String, Object?>{},
    );
  }

  final CaptchaMode mode;
  final String? siteKey;

  /// Origen del servidor de captcha (guardian), ya validado.
  final String? issuer;

  /// Por flujo: el nombre de la acción en guardian, o `false` si ese flujo no pide captcha.
  final Map<String, Object?> actions;

  static final _actionName = RegExp(r'^[a-z][a-z0-9_-]{0,31}$');

  /// Nombre de la acción a resolver, o `null` si no corresponde mostrar el desafío.
  String? challengeFor(CaptchaAction action) {
    if (mode == CaptchaMode.off || siteKey == null || issuer == null) {
      return null;
    }
    final value = actions[action.name];
    if (value == false) return null;
    if (value is String && _actionName.hasMatch(value)) return value;
    return action.name;
  }

  /// Solo `https` (o `http` contra la máquina local, para desarrollo).
  static String? _originOf(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null || uri.host.isEmpty) return null;
    const localHosts = {'localhost', '127.0.0.1', '10.0.2.2'};
    final allowed = uri.scheme == 'https' ||
        (uri.scheme == 'http' && localHosts.contains(uri.host));
    return allowed ? uri.origin : null;
  }
}

sealed class CaptchaOutcome {
  const CaptchaOutcome();
}

/// Se puede enviar el formulario. [token] es `null` si no hizo falta desafío.
class CaptchaPassed extends CaptchaOutcome {
  const CaptchaPassed(this.token);

  final String? token;
}

/// El usuario cerró el desafío: no se envía nada.
class CaptchaCancelled extends CaptchaOutcome {
  const CaptchaCancelled();
}
