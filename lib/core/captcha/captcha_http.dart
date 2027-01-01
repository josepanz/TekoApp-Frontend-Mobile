/// Cabecera y errores de captcha en las peticiones.
library;

import 'package:dio/dio.dart';

/// `null` sin token: la petición queda como siempre.
Options? captchaOptions(String? token) =>
    token == null ? null : Options(headers: {'X-Captcha-Token': token});

/// `CAPTCHA_REQUIRED` solo vale con 403 y `CAPTCHA_UNAVAILABLE` solo con 503.
String? captchaErrorCode(DioException error) {
  final body = error.response?.data;
  final errorBody = body is Map ? body['error'] : null;
  final code = errorBody is Map ? errorBody['errorCode'] : null;
  return switch ((error.response?.statusCode, code)) {
    (403, 'CAPTCHA_REQUIRED') => 'CAPTCHA_REQUIRED',
    (503, 'CAPTCHA_UNAVAILABLE') => 'CAPTCHA_UNAVAILABLE',
    _ => null,
  };
}
