/// Página que aloja el widget de guardian dentro del WebView, y los mensajes que devuelve a Dart.
/// Funciones puras, sin dependencias de plataforma.
library;

import 'dart:convert';

import 'captcha_view.dart';

/// Nombre del canal JavaScript entre la página y Dart.
const captchaChannelName = 'CaptchaBridge';

/// Espera máxima a que el iframe de guardian dé señales de vida. Cubre un arranque en frío del
/// servidor (plan gratuito) y el caso de un host o sitekey no permitidos, donde nunca responde.
const captchaLoadTimeout = Duration(seconds: 90);

String buildCaptchaPage(CaptchaViewRequest request) {
  String js(String value) => jsonEncode(value).replaceAll('<', r'\u003c');
  final script = const HtmlEscape(HtmlEscapeMode.attribute).convert(
    '${request.issuer}/captcha/v1/api.js?render=explicit&onload=onCaptchaApi',
  );
  return '''
<!doctype html>
<html>
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<style>body{margin:0;display:flex;justify-content:center;background:transparent}</style>
</head>
<body>
<div id="captcha"></div>
<script>
var alive = false;
function send(type, value) {
  $captchaChannelName.postMessage(JSON.stringify({type: type, value: value}));
}
window.addEventListener('message', function (event) {
  if (event.origin === ${js(request.issuer)}) alive = true;
});
setTimeout(function () {
  if (!alive) send('unavailable');
}, ${captchaLoadTimeout.inMilliseconds});
function onCaptchaApi() {
  window.guardianCaptcha.render('#captcha', {
    sitekey: ${js(request.siteKey)},
    action: ${js(request.action)},
    language: ${js(request.language)},
    theme: ${js(request.brightness.name)},
    callback: function (token) { send('token', token); }
  });
}
</script>
<script src="$script" async onerror="send('unavailable')"></script>
</body>
</html>
''';
}

sealed class CaptchaPageMessage {
  const CaptchaPageMessage();

  static final _token = RegExp(r'^[\x21-\x7E]{1,4096}$');

  /// `null` para cualquier mensaje que no tenga la forma esperada. El token va a una cabecera
  /// HTTP: solo se acepta ASCII visible.
  static CaptchaPageMessage? parse(String raw) {
    Object? json;
    try {
      json = jsonDecode(raw);
    } on FormatException {
      return null;
    }
    if (json is! Map) return null;
    final value = json['value'];
    return switch (json['type']) {
      'token' when value is String && _token.hasMatch(value) =>
        CaptchaPageToken(value),
      'unavailable' => const CaptchaPageUnavailable(),
      _ => null,
    };
  }
}

class CaptchaPageToken extends CaptchaPageMessage {
  const CaptchaPageToken(this.token);

  final String token;
}

class CaptchaPageUnavailable extends CaptchaPageMessage {
  const CaptchaPageUnavailable();
}
