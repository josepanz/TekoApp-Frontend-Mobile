import 'dart:developer' as developer;

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api_client/api_client.dart';
import '../api_client/api_client_provider.dart';
import '../auth/client_basic_auth.dart';
import 'captcha_config.dart';

class CaptchaConfigRepository {
  CaptchaConfigRepository(this._apiClient);

  final ApiClient _apiClient;

  /// Se consulta en cada envío, para respetar un cambio de modo sin reiniciar la app.
  ///
  /// Si no se puede leer, devuelve `off` y el formulario se envía igual: el error real (sin
  /// conexión, servidor caído o `CAPTCHA_REQUIRED`) lo informa el propio envío.
  Future<CaptchaConfig> fetch() async {
    try {
      final response = await _apiClient.raw.get<dynamic>(
        '/auth/captcha-config',
        options: ClientBasicAuth.options(),
      );
      return CaptchaConfig.fromJson(response.data);
    } on DioException catch (error) {
      developer.log(
        'No se pudo leer la configuración del captcha '
        '(${error.type.name}, status ${error.response?.statusCode})',
        name: 'captcha',
      );
      return CaptchaConfig.off;
    }
  }
}

final captchaConfigRepositoryProvider = Provider<CaptchaConfigRepository>(
  (ref) => CaptchaConfigRepository(ref.watch(apiClientProvider)),
);
