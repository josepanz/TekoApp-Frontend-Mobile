import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'client_basic_auth.dart';
import 'token_storage_keys.dart';

/// Resultado de un refresh: el access token nuevo, o el error transitorio (red, 429, 5xx) que no
/// permite saber si la sesión sigue viva. Ambos `null`: la sesión ya no existe.
typedef _RefreshOutcome = ({String? accessToken, DioException? transientError});

/// Refresh automático (ver `openspec/specs/auth-and-session.md`): un 401 en cualquier request que
/// no sea el propio login/nonce/refresh-token/public-key/logout dispara `POST /auth/refresh-token` una
/// sola vez (el cookie jar de `ApiClient` ya adjunta la cookie `refreshToken` sola, ver
/// `openspec/decisions.md`) y reintenta el request original.
///
/// Solo un 401/403 del refresh significa sesión vencida: se borra el `accessToken`, se avisa por
/// [onSessionExpired] y se deja pasar el 401 original. Ante red caída, 429 o 5xx se conserva la
/// sesión y el caller recibe el error del refresh.
///
/// El backend rota el refresh token en cada uso; la cookie nueva la guarda el `CookieManager`.
///
/// Refrescos concurrentes coordinados (ver M-01): si dos 401 llegan casi al mismo tiempo,
/// comparten el MISMO `POST /auth/refresh-token` en vuelo en vez de disparar uno cada uno — si
/// el backend rota/invalida el refresh token al usarlo, el segundo hubiera fallado solo y
/// deslogueado al usuario aunque el primero haya salido bien.
class RefreshTokenInterceptor extends Interceptor {
  RefreshTokenInterceptor(
    this._dio, {
    FlutterSecureStorage? secureStorage,
    this.onSessionExpired,
  }) : _secureStorage = secureStorage ?? const FlutterSecureStorage();

  final Dio _dio;
  final FlutterSecureStorage _secureStorage;

  final void Function()? onSessionExpired;

  /// Marca en `RequestOptions.extra` de un request ya reintentado: un segundo 401 no vuelve a
  /// refrescar (evita un bucle refresh → reintento → 401).
  static const _retriedKey = 'refreshTokenRetried';

  /// `null` cuando no hay ningún refresh en vuelo. Mientras haya uno, los 401 que lleguen
  /// esperan este mismo resultado en vez de disparar un segundo request.
  Completer<_RefreshOutcome>? _refreshCompleter;

  // Comparan contra `RequestOptions.path` (el string relativo que cada call-site pasa a
  // `dio.get/post(...)`), NO contra la URL absoluta. Desde que `/v1` vive en el `baseUrl` de
  // `ApiClient` (ver `api_client.dart`) y ya no se escribe a mano por call-site, estos paths van
  // SIN el prefijo — si alguno de los cuatro vuelve a llevar `/v1` a mano, esta lista deja de
  // matchear en silencio y el interceptor intentaría refrescar sobre su propio login/refresh.
  static const _excludedPaths = {
    '/auth/captcha-config',
    '/auth/login',
    '/auth/login/mfa',
    '/auth/nonce',
    '/auth/public-key',
    '/auth/refresh-token',
    '/auth/logout',
  };

  @override
  void onError(DioException err, ErrorInterceptorHandler handler) async {
    final path = err.requestOptions.path;
    if (err.response?.statusCode != 401 ||
        _excludedPaths.contains(path) ||
        err.requestOptions.extra[_retriedKey] == true) {
      return handler.next(err);
    }

    final outcome = await _refresh();
    final newAccessToken = outcome.accessToken;
    if (newAccessToken == null) {
      return handler.next(outcome.transientError ?? err);
    }

    try {
      final retryOptions = err.requestOptions
        ..extra[_retriedKey] = true
        ..headers['Authorization'] = 'Bearer $newAccessToken';
      final retryResponse = await _dio.fetch<dynamic>(retryOptions);
      return handler.resolve(retryResponse);
    } on DioException catch (retryError) {
      return handler.next(retryError);
    }
  }

  /// Devuelve el accessToken nuevo, o `null` si no se pudo renovar. Público porque el socket de
  /// ubicaciones también renueva por acá (ver `ApiClient.refreshAccessToken`).
  Future<String?> refreshAccessToken() async => (await _refresh()).accessToken;

  /// Si ya hay un refresh en vuelo, espera ese mismo resultado en vez de disparar un segundo
  /// `POST /auth/refresh-token`.
  Future<_RefreshOutcome> _refresh() {
    final inFlight = _refreshCompleter;
    if (inFlight != null && !inFlight.isCompleted) {
      return inFlight.future;
    }
    final completer = Completer<_RefreshOutcome>();
    _refreshCompleter = completer;
    unawaited(_performRefresh(completer));
    return completer.future;
  }

  Future<void> _performRefresh(Completer<_RefreshOutcome> completer) async {
    try {
      final refreshResponse = await _dio.post<Map<String, dynamic>>(
        '/auth/refresh-token',
        options: ClientBasicAuth.options(),
      );
      final newAccessToken = refreshResponse.data?['accessToken'] as String?;
      if (newAccessToken != null) {
        await _secureStorage.write(
          key: TokenStorageKeys.accessToken,
          value: newAccessToken,
        );
      }
      completer.complete(
        (accessToken: newAccessToken, transientError: null),
      );
    } on DioException catch (error) {
      final status = error.response?.statusCode;
      if (status == 401 || status == 403) {
        await _secureStorage.delete(key: TokenStorageKeys.accessToken);
        completer.complete((accessToken: null, transientError: null));
        onSessionExpired?.call();
      } else {
        completer.complete((accessToken: null, transientError: error));
      }
    } finally {
      // Limpiá SIEMPRE, pase lo que pase, o el interceptor queda trabado esperando para
      // siempre un refresh que ya terminó, y ningún 401 futuro puede disparar uno nuevo.
      _refreshCompleter = null;
    }
  }
}
