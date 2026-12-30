// Suite: cabecera X-Captcha-Token y errores de captcha en login y registro
// Casos: CP-MOB-AUTH-033..034 (ver test/qa/casos/CP-AUTH.md)
// Tipo: unitaria   Prioridad: P0
// Precondiciones: Dio mockeado; par RSA generado en el test
// Trazabilidad: AUTH-1 captcha; openspec/specs/auth-and-session.md
import 'package:basic_utils/basic_utils.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';
import 'package:tekoapp_mobile/features/auth/data/auth_repository.dart';
import 'package:tekoapp_mobile/features/auth/models/login_failure.dart';
import 'package:tekoapp_mobile/features/auth/models/register_failure.dart';

class _MockDio extends Mock implements Dio {}

void main() {
  late _MockDio dio;
  late AuthRepository repository;
  late String publicKeyPem;
  Options? sent;

  setUpAll(() {
    final keyPair = CryptoUtils.generateRSAKeyPair(keySize: 2048);
    publicKeyPem = CryptoUtils.encodeRSAPublicKeyToPem(
      keyPair.publicKey as RSAPublicKey,
    );
  });

  Response<Map<String, dynamic>> ok(String path, Map<String, dynamic> data) =>
      Response(requestOptions: RequestOptions(path: path), data: data);

  DioException rejected(String path, int status, String errorCode) =>
      DioException(
        requestOptions: RequestOptions(path: path),
        response: Response(
          requestOptions: RequestOptions(path: path),
          statusCode: status,
          data: {
            'error': {'errorCode': errorCode},
          },
        ),
      );

  setUp(() {
    sent = null;
    dio = _MockDio();
    when(() => dio.interceptors).thenReturn(Interceptors());
    repository = AuthRepository(ApiClient(dio: dio));
    when(
      () => dio.get<Map<String, dynamic>>(
        '/auth/public-key',
        options: any(named: 'options'),
      ),
    ).thenAnswer(
      (_) async => ok('/auth/public-key', {'publicKeyPem': publicKeyPem}),
    );
    when(
      () => dio.post<Map<String, dynamic>>(
        '/auth/nonce',
        options: any(named: 'options'),
      ),
    ).thenAnswer((_) async => ok('/auth/nonce', {'nonce': 'n'}));
  });

  void stubLogin({DioException? error}) {
    when(
      () => dio.post<Map<String, dynamic>>(
        '/auth/login',
        data: any(named: 'data'),
        options: any(named: 'options'),
      ),
    ).thenAnswer((invocation) async {
      sent = invocation.namedArguments[#options] as Options;
      if (error != null) throw error;
      return ok('/auth/login', {'login': false});
    });
  }

  void stubRegister({DioException? error}) {
    when(
      () => dio.post<dynamic>(
        '/onboarding',
        data: any(named: 'data'),
        options: any(named: 'options'),
      ),
    ).thenAnswer((invocation) async {
      sent = invocation.namedArguments[#options] as Options;
      if (error != null) throw error;
      return ok('/onboarding', {'accepted': true});
    });
  }

  Future<void> login({String? token}) => repository.login(
        email: 'a@b.com',
        password: 'pass',
        captchaToken: token,
      );

  Future<void> register({String? token}) => repository.register(
        firstName: 'Ana',
        lastName: 'Paz',
        email: 'a@b.com',
        phoneNumber: '0981',
        password: 'S3cr3t!Pass',
        confirmPassword: 'S3cr3t!Pass',
        acceptTerms: true,
        captchaToken: token,
      );

  test('login y registro mandan el token en X-Captcha-Token', () async {
    stubLogin();
    stubRegister();

    await login(token: 'gct1.a');
    expect(sent!.headers!['X-Captcha-Token'], 'gct1.a');
    expect(sent!.headers!['Authorization'], startsWith('Basic '));

    await register(token: 'gct1.b');
    expect(sent!.headers!['X-Captcha-Token'], 'gct1.b');
  });

  test('sin desafío no va la cabecera', () async {
    stubLogin();
    stubRegister();

    await login();
    expect(sent!.headers, isNot(contains('X-Captcha-Token')));

    await register();
    expect(sent!.headers, isNot(contains('X-Captcha-Token')));
  });

  test('login distingue CAPTCHA_REQUIRED y CAPTCHA_UNAVAILABLE', () async {
    stubLogin(error: rejected('/auth/login', 403, 'CAPTCHA_REQUIRED'));
    await expectLater(login(), throwsA(isA<CaptchaRequiredFailure>()));

    stubLogin(error: rejected('/auth/login', 503, 'CAPTCHA_UNAVAILABLE'));
    await expectLater(login(), throwsA(isA<CaptchaUnavailableFailure>()));
  });

  test('registro distingue CAPTCHA_REQUIRED y CAPTCHA_UNAVAILABLE', () async {
    stubRegister(error: rejected('/onboarding', 403, 'CAPTCHA_REQUIRED'));
    await expectLater(
      register(),
      throwsA(isA<RegisterCaptchaRequiredFailure>()),
    );

    stubRegister(error: rejected('/onboarding', 503, 'CAPTCHA_UNAVAILABLE'));
    await expectLater(
      register(),
      throwsA(isA<RegisterCaptchaUnavailableFailure>()),
    );
  });
}
