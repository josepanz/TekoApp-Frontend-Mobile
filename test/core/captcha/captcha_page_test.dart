// Suite: página del widget de guardian y mensajes del canal JavaScript
// Casos: CP-MOB-AUTH-032 (ver test/qa/casos/CP-AUTH.md)
// Tipo: unitaria   Prioridad: P0
// Precondiciones: ninguna (funciones puras)
// Trazabilidad: AUTH-1 captcha; openspec/decisions.md "Captcha de guardian en un WebView"
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekoapp_mobile/core/captcha/captcha_page.dart';
import 'package:tekoapp_mobile/core/captcha/captcha_view.dart';

void main() {
  CaptchaViewRequest request({String siteKey = 'sk_test'}) =>
      CaptchaViewRequest(
        issuer: 'https://guardian.test',
        siteKey: siteKey,
        action: 'login',
        language: 'es',
        brightness: Brightness.dark,
      );

  test('carga api.js del issuer y renderiza con sitekey, acción e idioma', () {
    final page = buildCaptchaPage(request());

    expect(page, contains('https://guardian.test/captcha/v1/api.js'));
    expect(page, contains('render=explicit'));
    expect(page, contains('sitekey: "sk_test"'));
    expect(page, contains('action: "login"'));
    expect(page, contains('language: "es"'));
    expect(page, contains('theme: "dark"'));
  });

  test('un valor del backend no puede salirse del script', () {
    final page = buildCaptchaPage(
      request(siteKey: '"</script><script>alert(1)</script>'),
    );

    expect(page, isNot(contains('</script><script>alert(1)')));
  });

  test('acepta un token y el aviso de no disponible', () {
    final token = CaptchaPageMessage.parse('{"type":"token","value":"gct1.a"}');

    expect((token! as CaptchaPageToken).token, 'gct1.a');
    expect(
      CaptchaPageMessage.parse('{"type":"unavailable"}'),
      isA<CaptchaPageUnavailable>(),
    );
  });

  test('ignora mensajes mal formados o tokens inválidos para una cabecera', () {
    for (final raw in [
      'no es json',
      '[]',
      '{"type":"otro"}',
      '{"type":"token"}',
      '{"type":"token","value":""}',
      r'{"type":"token","value":"a\r\nX-Otro: 1"}',
    ]) {
      expect(CaptchaPageMessage.parse(raw), isNull, reason: raw);
    }
  });
}
