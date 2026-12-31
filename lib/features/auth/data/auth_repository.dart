import 'dart:async';
import 'dart:developer' as developer;

import 'package:cookie_jar/cookie_jar.dart';
import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../../core/api_client/api_client.dart';
import '../../../core/auth/client_basic_auth.dart';
import '../../../core/auth/rsa_encryptor.dart';
import '../../../core/auth/token_storage_keys.dart';
import '../../../core/auth/user_summary.dart';
import '../models/login_failure.dart';
import '../models/login_result.dart';
import '../models/register_failure.dart';
import '../models/scope_failure.dart';

/// Llamadas a `/auth/*` — equivalente a `features/auth` en TekoApp-Web, pero sin BFF: acá el
/// secret de Basic Auth de cliente vive en la config de la app, no server-side (ver
/// `.agents/rules/auth.md`, sección "Qué NO replicar del BFF de TekoApp-Web").
class AuthRepository {
  AuthRepository(
    this._apiClient, {
    FlutterSecureStorage? secureStorage,
    CookieJar? cookieJar,
    Duration logoutTimeout = const Duration(seconds: 10),
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _cookieJar = cookieJar,
        _logoutTimeout = logoutTimeout;

  final ApiClient _apiClient;
  final FlutterSecureStorage _secureStorage;
  final CookieJar? _cookieJar;
  final Duration _logoutTimeout;

  static const accessTokenStorageKey = TokenStorageKeys.accessToken;

  Future<String?> readAccessToken() =>
      _secureStorage.read(key: TokenStorageKeys.accessToken);

  /// `POST /auth/logout`: revoca la sesión en el backend. La credencial es la cookie
  /// `refreshToken` (la adjunta el cookie jar), así que hay que llamarlo ANTES de [clearSession].
  ///
  /// Mejor esfuerzo: nunca lanza, porque el logout local no puede depender de la red. Se cancela
  /// a los `logoutTimeout` para no retener al usuario y para que una respuesta tardía no pise las
  /// cookies de un login posterior.
  Future<void> revokeSession() async {
    final cancelToken = CancelToken();
    final timer = Timer(_logoutTimeout, cancelToken.cancel);
    try {
      await _apiClient.raw.post<dynamic>(
        '/auth/logout',
        options: ClientBasicAuth.options(),
        cancelToken: cancelToken,
      );
    } on DioException catch (error) {
      developer.log(
        'No se pudo cerrar la sesión en el backend '
        '(${error.type.name}, status ${error.response?.statusCode})',
        name: 'auth',
      );
    } finally {
      timer.cancel();
    }
  }

  /// Limpia el estado local de sesión por completo: `accessToken` + la cookie `refreshToken` (si
  /// hay un cookie jar disponible — en tests no siempre se inyecta uno). Se usa en el logout
  /// explícito (después de [revokeSession]) y cuando el backend rechaza el refresh.
  Future<void> clearSession() async {
    await _secureStorage.delete(key: TokenStorageKeys.accessToken);
    await _cookieJar?.deleteAll();
  }

  /// Opt-in de login biométrico (ver `openspec/specs/biometric-login.md`): guarda email +
  /// contraseña en el mismo `flutter_secure_storage` que ya usa `accessToken`. Se llama solo
  /// tras un login exitoso y con confirmación explícita del usuario — nunca automático.
  Future<void> saveBiometricCredentials({
    required String email,
    required String password,
  }) async {
    await _secureStorage.write(
      key: TokenStorageKeys.biometricEmail,
      value: email,
    );
    await _secureStorage.write(
      key: TokenStorageKeys.biometricPassword,
      value: password,
    );
  }

  /// Desactiva el opt-in (switch en `profile_screen.dart`) — a diferencia de `clearSession()`,
  /// esto SÍ tiene que borrar las credenciales guardadas: es la única forma de hacerlo.
  Future<void> clearBiometricCredentials() async {
    await _secureStorage.delete(key: TokenStorageKeys.biometricEmail);
    await _secureStorage.delete(key: TokenStorageKeys.biometricPassword);
  }

  /// Si hay credenciales guardadas, la pantalla de login puede ofrecer el botón biométrico.
  Future<bool> hasBiometricCredentials() async {
    final email =
        await _secureStorage.read(key: TokenStorageKeys.biometricEmail);
    return email != null;
  }

  /// `null` si no hay credenciales guardadas (o quedaron a medio escribir — nunca debería pasar,
  /// pero un email sin password no es un estado usable). El caller repite el login normal
  /// (`login(email:, password:)`) con lo que devuelve acá, nunca un camino de sesión paralelo.
  Future<({String email, String password})?> readBiometricCredentials() async {
    final email =
        await _secureStorage.read(key: TokenStorageKeys.biometricEmail);
    final password = await _secureStorage.read(
      key: TokenStorageKeys.biometricPassword,
    );
    if (email == null || password == null) return null;
    return (email: email, password: password);
  }

  /// `GET /auth/public-key` — clave pública RSA para cifrar el login (ver
  /// `openspec/decisions.md`, sección "Cifrado RSA del login").
  ///
  /// El prefijo `/v1` (todas las rutas del backend están versionadas, ver `main.ts`) vive en el
  /// `baseUrl` de `ApiClient` — este path va relativo, sin escribirlo a mano (ver M-07 del
  /// WORKPLAN de platform-hardening-2026-09).
  Future<String> fetchPublicKeyPem() async {
    final response = await _apiClient.raw.get<Map<String, dynamic>>(
      '/auth/public-key',
      options: ClientBasicAuth.options(),
    );
    return response.data!['publicKeyPem'] as String;
  }

  /// `POST /auth/nonce` — nonce anti-replay de uso único, viaja dentro del payload cifrado.
  Future<String> fetchNonce() async {
    final response = await _apiClient.raw.post<Map<String, dynamic>>(
      '/auth/nonce',
      options: ClientBasicAuth.options(),
    );
    return response.data!['nonce'] as String;
  }

  /// Flujo completo: `fetchPublicKeyPem` + `fetchNonce` → cifrar `{password, nonce}` → `POST
  /// /auth/login`. Persiste el `accessToken` en almacenamiento seguro cuando el login es exitoso
  /// (el `refreshToken` lo captura el cookie jar de `ApiClient`, nunca viaja en el body — ver
  /// `openspec/decisions.md`).
  Future<LoginResult> login({
    required String email,
    required String password,
    String? captchaToken,
  }) async {
    try {
      final encryptedPassword = await encryptPassword(password);

      final response = await _apiClient.raw.post<Map<String, dynamic>>(
        '/auth/login',
        data: {'email': email, 'encryptedPassword': encryptedPassword},
        options: _publicOptions(captchaToken),
      );

      // Con MFA todavía no hay sesión: solo el desafío para `loginWithMfa`.
      if (response.data?['mfaRequired'] == true) {
        return LoginResult(
          success: false,
          mfaToken: response.data!['mfaToken'] as String,
        );
      }

      return _openSession(response.data);
    } on DioException catch (error) {
      throw _classifyLogin(error);
    }
  }

  /// `POST /auth/login/mfa`: segundo paso del login, sin captcha. Se manda exactamente uno entre
  /// [code] (TOTP) y [recoveryCode]. No se envía `rememberMe`: el backend conserva el del primer
  /// paso.
  Future<LoginResult> loginWithMfa({
    required String mfaToken,
    String? code,
    String? recoveryCode,
  }) async {
    assert((code == null) != (recoveryCode == null));
    try {
      final response = await _apiClient.raw.post<Map<String, dynamic>>(
        '/auth/login/mfa',
        data: {
          'mfaToken': mfaToken,
          if (code != null) 'code': code,
          if (recoveryCode != null) 'recoveryCode': recoveryCode,
        },
        options: ClientBasicAuth.options(),
      );
      return _openSession(response.data);
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) {
        switch (_errorCode(error)) {
          case 'MFA_INVALID_CODE':
            throw const MfaInvalidCodeFailure();
          case 'MFA_CHALLENGE_EXPIRED':
            throw const MfaChallengeExpiredFailure();
        }
      }
      throw _classifyLogin(error);
    }
  }

  /// Pide clave pública y nonce de un solo uso y cifra `{password, nonce}`: el mismo formato que
  /// exigen el login y la reautenticación del MFA.
  Future<String> encryptPassword(String password) async {
    final publicKeyPem = await fetchPublicKeyPem();
    final nonce = await fetchNonce();
    return RsaEncryptor(
      publicKeyPem,
    ).encryptLoginPayload(password: password, nonce: nonce);
  }

  /// Persiste el `accessToken` de un login completado.
  Future<LoginResult> _openSession(Map<String, dynamic>? data) async {
    final accessToken = data?['accessToken'] as String?;
    if (accessToken != null) {
      await _secureStorage.write(
        key: TokenStorageKeys.accessToken,
        value: accessToken,
      );
    }
    return LoginResult(
      success: data?['login'] as bool? ?? false,
      accessToken: accessToken,
    );
  }

  /// `POST /onboarding` (registro público, sin sesión). El 202 es igual si el correo es nuevo o ya
  /// tiene cuenta, así que no devuelve nada del usuario. Cifra `password`/`confirmPassword` cada
  /// uno por separado con RSA-OAEP (sin el envelope `{password, nonce}` del login, ver
  /// `OnboardingApiService.onboarding` del backend: desencripta cada campo suelto).
  Future<void> register({
    required String firstName,
    required String lastName,
    required String email,
    required String phoneNumber,
    required String password,
    required String confirmPassword,
    required bool acceptTerms,
    String? captchaToken,
  }) async {
    try {
      final publicKeyPem = await fetchPublicKeyPem();
      final encryptor = RsaEncryptor(publicKeyPem);

      await _apiClient.raw.post<dynamic>(
        '/onboarding',
        data: {
          'firstName': firstName,
          'lastName': lastName,
          'email': email,
          'phoneNumber': phoneNumber,
          'password': encryptor.encryptValue(password),
          'confirmPassword': encryptor.encryptValue(confirmPassword),
          'acceptTerms': acceptTerms,
        },
        options: _publicOptions(captchaToken),
      );
    } on DioException catch (error) {
      throw _classifyRegister(error);
    }
  }

  /// Cualquier respuesta de error del servidor → servicio no disponible. Sin respuesta (timeout/sin red) → sin conexión.
  RegisterFailure _classifyRegister(DioException error) {
    switch (_captchaErrorCode(error)) {
      case 'CAPTCHA_REQUIRED':
        return const RegisterCaptchaRequiredFailure();
      case 'CAPTCHA_UNAVAILABLE':
        return const RegisterCaptchaUnavailableFailure();
    }
    if (error.response != null) {
      return const RegisterServiceUnavailableFailure();
    }
    return const RegisterNoConnectionFailure();
  }

  /// `GET /auth/scope` — datos frescos del usuario (nunca decodificar el JWT localmente, ver
  /// `.agents/rules/auth.md`). Un 401 ya intentó refrescar transparentemente vía
  /// `RefreshTokenInterceptor`; si llega acá es porque el refresh también falló (sesión vencida de
  /// verdad). 5xx/sin conexión son un estado distinto — nunca implican cerrar sesión.
  Future<UserSummary> fetchScope() async {
    try {
      final response = await _apiClient.raw.get<Map<String, dynamic>>(
        '/auth/scope',
      );
      return UserSummary.fromJson(
        response.data!['user'] as Map<String, dynamic>,
      );
    } on DioException catch (error) {
      if (error.response?.statusCode == 401) {
        throw const SessionExpiredFailure();
      }
      throw const ScopeUnavailableFailure();
    }
  }

  /// Basic Auth de cliente y, si hubo desafío, el token de captcha de un solo uso.
  Options _publicOptions(String? captchaToken) {
    final options = ClientBasicAuth.options();
    if (captchaToken != null) {
      options.headers!['X-Captcha-Token'] = captchaToken;
    }
    return options;
  }

  /// `CAPTCHA_REQUIRED` solo vale con 403 y `CAPTCHA_UNAVAILABLE` solo con 503.
  String? _captchaErrorCode(DioException error) {
    final body = error.response?.data;
    final errorBody = body is Map ? body['error'] : null;
    final code = errorBody is Map ? errorBody['errorCode'] : null;
    return switch ((error.response?.statusCode, code)) {
      (403, 'CAPTCHA_REQUIRED') => 'CAPTCHA_REQUIRED',
      (503, 'CAPTCHA_UNAVAILABLE') => 'CAPTCHA_UNAVAILABLE',
      _ => null,
    };
  }

  Object? _errorCode(DioException error) {
    final body = error.response?.data;
    final errorBody = body is Map ? body['error'] : null;
    return errorBody is Map ? errorBody['errorCode'] : null;
  }

  /// 429 con `ACCOUNT_TEMPORARILY_LOCKED` → bloqueo temporal por intentos fallidos. Un 429 sin ese
  /// código es el límite general de pedidos del servidor → [RateLimitedFailure] (con el header
  /// `Retry-After` si viene), nunca el aviso de "revisá tu correo". 401 `USER_BLOCKED` → bloqueo administrativo.
  /// Cualquier otro 401 → credenciales inválidas (mensaje genérico, nunca distinguir causa; el
  /// backend responde lo mismo para correo inexistente, contraseña incorrecta, cuenta sin
  /// contraseña y correo sin verificar).
  /// Cualquier otra respuesta del servidor → servicio no disponible. Sin respuesta (timeout/sin
  /// red) → sin conexión. Nunca colapsar estos casos (ver `specs/auth-and-session.md`).
  LoginFailure _classifyLogin(DioException error) {
    final response = error.response;
    final status = response?.statusCode;
    final body = response?.data;
    final errorBody = body is Map ? body['error'] : null;
    final errorMap = errorBody is Map ? errorBody : const <Object?, Object?>{};
    final errorCode = errorMap['errorCode'];

    switch (_captchaErrorCode(error)) {
      case 'CAPTCHA_REQUIRED':
        return const CaptchaRequiredFailure();
      case 'CAPTCHA_UNAVAILABLE':
        return const CaptchaUnavailableFailure();
    }
    if (errorCode == 'ACCOUNT_TEMPORARILY_LOCKED') {
      return _lockedFailure(response!, errorMap);
    }
    if (status == 429) {
      final seconds = _retryAfterSeconds(response!, errorMap);
      return RateLimitedFailure(
        retryAfter:
            seconds == null || seconds < 0 ? null : Duration(seconds: seconds),
      );
    }
    if (status == 401) {
      if (errorCode == 'USER_BLOCKED') return const AccountBlockedFailure();
      return const InvalidCredentialsFailure();
    }
    if (response != null) {
      return const ServiceUnavailableFailure();
    }
    return const NoConnectionFailure();
  }

  AccountLockedFailure _lockedFailure(
    Response<dynamic> response,
    Map<Object?, Object?> errorMap,
  ) {
    final details = errorMap['details'];
    final detailsMap = details is Map ? details : const <Object?, Object?>{};
    final lockedUntil = DateTime.tryParse('${detailsMap['lockedUntil'] ?? ''}');

    int? seconds = _retryAfterSeconds(response, errorMap);
    if (seconds == null && lockedUntil != null) {
      seconds = lockedUntil.difference(DateTime.now()).inSeconds;
    }
    return AccountLockedFailure(
      retryAfter:
          seconds == null || seconds < 0 ? null : Duration(seconds: seconds),
      lockedUntil: lockedUntil,
    );
  }

  int? _retryAfterSeconds(
    Response<dynamic> response,
    Map<Object?, Object?> errorMap,
  ) {
    final details = errorMap['details'];
    final detailsMap = details is Map ? details : const <Object?, Object?>{};
    return _asSeconds(detailsMap['retryAfter']) ??
        _asSeconds(errorMap['retryAfter']) ??
        _asSeconds(response.headers.value('retry-after'));
  }

  int? _asSeconds(Object? value) {
    if (value is num) return value.ceil();
    if (value is String) return int.tryParse(value);
    return null;
  }
}
