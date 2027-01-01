import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:dio_cookie_manager/dio_cookie_manager.dart';
import '../auth/bearer_auth_interceptor.dart';
import '../auth/refresh_token_interceptor.dart';
import '../config/env.dart';
import 'consent_required_interceptor.dart';
import 'envelope_interceptor.dart';
import 'locale_header_interceptor.dart';
import 'retry_on_transient_error_interceptor.dart';
import 'user_agent_interceptor.dart';

/// Único lugar que conoce la URL real del backend y arma el cliente HTTP — ningún `data/` de un
/// dominio crea su propio `Dio` (ver `.agents/rules/flutter-architecture.md`).
///
/// `cookieJar` adjunta/captura el `refreshToken` (viaja solo como cookie httpOnly, ver
/// `openspec/decisions.md`) — se pasa `null` en tests/smoke-checks que no lo necesitan.
/// `onConsentRequired` conecta con `ConsentGateway` (ver `features/legal_consents`) — `null` en
/// tests/smoke-checks que no ejercitan ese flujo, en cuyo caso un `403 CONSENT_REQUIRED` pasa como
/// cualquier otro error sin reintento. `onSessionExpired` avisa que el backend rechazó el refresh
/// (ver `session_expired_bridge.dart`). Orden de interceptors: `User-Agent` de la app → Bearer (adjunta el `accessToken`) →
/// `x-lang` (idioma activo, para que el backend traduzca sus propios mensajes de error) →
/// refresh-en-401 (lo renueva si hace falta) → consentimiento-en-403 (pide aceptación y reintenta)
/// → retry-transitorio (reintenta `GET`/`HEAD` que nunca llegaron a tener respuesta, ver M-02) →
/// envelope (desenvuelve `{success,data,message,timestamp,path}`, mismo contrato que
/// `core/api-client/client.ts` en TekoApp-Web).
class ApiClient {
  ApiClient({
    Dio? dio,
    CookieJar? cookieJar,
    Future<bool> Function()? onConsentRequired,
    void Function()? onSessionExpired,
  }) : _dio = dio ?? _buildDefaultDio() {
    if (cookieJar != null) {
      _dio.interceptors.add(CookieManager(cookieJar));
    }
    _dio.interceptors.add(UserAgentInterceptor());
    _dio.interceptors.add(BearerAuthInterceptor());
    _dio.interceptors.add(LocaleHeaderInterceptor());
    _refreshInterceptor = RefreshTokenInterceptor(
      _dio,
      onSessionExpired: onSessionExpired,
    );
    _dio.interceptors.add(_refreshInterceptor);
    if (onConsentRequired != null) {
      _dio.interceptors.add(
        ConsentRequiredInterceptor(_dio, onConsentRequired),
      );
    }
    _dio.interceptors.add(RetryOnTransientErrorInterceptor(_dio));
    _dio.interceptors.add(EnvelopeInterceptor());
  }

  final Dio _dio;
  late final RefreshTokenInterceptor _refreshInterceptor;

  Dio get raw => _dio;

  /// Renueva el access token compartiendo el refresh en vuelo con los 401 de las requests.
  /// `null` si no se pudo renovar.
  Future<String?> refreshAccessToken() =>
      _refreshInterceptor.refreshAccessToken();

  static Dio _buildDefaultDio() {
    return Dio(
      BaseOptions(
        // El backend estandarizó TODAS sus rutas bajo `/v1` (`defaultVersion: '1'` en su
        // `main.ts`). Se centraliza acá, una sola vez, en vez de escribirlo a mano en cada
        // call-site (así quedaba antes en auth/onboarding/uploads, ver M-07 del WORKPLAN de
        // platform-hardening-2026-09) — ningún path de `data/` debe empezar con `/v1` de nuevo.
        baseUrl: '${Env.apiBaseUrl}/v1',
        // Render free tier (backend real de todos los ambientes hoy, ver openspec/decisions.md)
        // apaga la instancia tras inactividad y tarda en "despertar" — medido en la práctica:
        // ~63s en un cold start real (2026-09-01), sube a <1s ya despierta. Con el timeout viejo
        // (10s/15s) cualquier request durante ese arranque fallaba con NoConnectionFailure,
        // indistinguible de "no conecta al backend" para quien prueba la app recién abierta.
        connectTimeout: const Duration(seconds: 90),
        receiveTimeout: const Duration(seconds: 90),
        headers: const {'Content-Type': 'application/json'},
      ),
    );
  }
}
