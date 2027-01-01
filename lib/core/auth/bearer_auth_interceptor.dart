import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../config/env.dart';
import 'public_client_routes.dart';
import 'token_storage_keys.dart';

/// Credenciales de cada request. En las rutas previas a la sesión ([publicClientPaths]) manda
/// `X-Client-Id` y quita cualquier `Authorization`; en el resto adjunta
/// `Authorization: Bearer <accessToken>` si la request no trae uno propio.
/// Ver `openspec/specs/api-client.md`.
class BearerAuthInterceptor extends Interceptor {
  BearerAuthInterceptor({FlutterSecureStorage? secureStorage})
      : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _secureStorage;

  @override
  void onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    if (publicClientPaths.contains(options.path)) {
      options.headers.remove('Authorization');
      options.headers[clientIdHeader] = Env.clientId;
    } else if (!options.headers.containsKey('Authorization')) {
      final token = await _secureStorage.read(
        key: TokenStorageKeys.accessToken,
      );
      if (token != null) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    }
    handler.next(options);
  }
}
