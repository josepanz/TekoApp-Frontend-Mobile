import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../config/env.dart';
import 'guardian_captcha_view.dart';

/// Datos de un desafío puntual.
class CaptchaViewRequest {
  const CaptchaViewRequest({
    required this.issuer,
    required this.siteKey,
    required this.action,
    required this.language,
    required this.brightness,
  });

  final String issuer;
  final String siteKey;
  final String action;
  final String language;
  final Brightness brightness;
}

/// Construye la vista que resuelve el desafío. Es el único punto que conoce el WebView: los tests
/// lo reemplazan por una vista falsa y nunca hablan con guardian.
typedef CaptchaViewBuilder = Widget Function(
  CaptchaViewRequest request, {
  required ValueChanged<String> onToken,
  required VoidCallback onUnavailable,
});

final captchaViewBuilderProvider = Provider<CaptchaViewBuilder>(
  (ref) => (request, {required onToken, required onUnavailable}) =>
      GuardianCaptchaView(
        request: request,
        host: Env.captchaHost,
        onToken: onToken,
        onUnavailable: onUnavailable,
      ),
);
