import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tekoapp_mobile/core/api_client/api_client.dart';

/// Responde a todo en memoria y registra los headers con los que salió cada request.
class _RecordingAdapter implements HttpClientAdapter {
  final requests = <({String path, Map<String, dynamic> headers})>[];
  var _scopeCalls = 0;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add((path: options.path, headers: Map.of(options.headers)));
    final expired = options.path == '/auth/scope' && _scopeCalls++ == 0;
    return ResponseBody.fromString(
      jsonEncode({'accessToken': 'token-nuevo'}),
      expired ? 401 : 200,
      headers: {
        Headers.contentTypeHeader: [Headers.jsonContentType],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

// Suite: identificación de la app en las rutas previas a la sesión, a través de `ApiClient`.
// Casos: CP-MOB-AUTH-062..063 (ver test/qa/casos/CP-AUTH.md)
// Tipo: integración   Prioridad: P0
// Precondiciones: adapter HTTP en memoria; secure storage simulado con un token guardado.
// Trazabilidad: clientes públicos del backend (X-Client-Id).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const storage = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  late _RecordingAdapter adapter;
  late ApiClient apiClient;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    var token = 'token-viejo';
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storage, (call) async {
      if (call.method == 'read') return token;
      if (call.method == 'write') {
        token = (call.arguments as Map)['value'] as String;
      }
      return null;
    });
    adapter = _RecordingAdapter();
    apiClient = ApiClient(
      dio: Dio(BaseOptions(baseUrl: 'http://backend.test/v1'))
        ..httpClientAdapter = adapter,
    );
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(storage, null);
  });

  test('una ruta previa a la sesión sale sin Authorization y con X-Client-Id',
      () async {
    // Arrange: hay un access token guardado.

    // Act
    await apiClient.raw.post<dynamic>('/auth/nonce');

    // Assert
    final headers = adapter.requests.single.headers;
    expect(headers['X-Client-Id'], 'tekoapp-mobile');
    expect(headers.containsKey('Authorization'), isFalse);
  });

  test('en un 401 renueva sin Bearer y reintenta la ruta de usuario con él',
      () async {
    // Arrange: el primer `/auth/scope` responde 401.

    // Act
    await apiClient.raw.get<dynamic>('/auth/scope');

    // Assert
    expect(
      adapter.requests.map((r) => r.path),
      ['/auth/scope', '/auth/refresh-token', '/auth/scope'],
    );
    final [first, refresh, retry] = adapter.requests;
    expect(first.headers['Authorization'], 'Bearer token-viejo');
    expect(first.headers.containsKey('X-Client-Id'), isFalse);
    expect(refresh.headers['X-Client-Id'], 'tekoapp-mobile');
    expect(refresh.headers.containsKey('Authorization'), isFalse);
    expect(retry.headers['Authorization'], 'Bearer token-nuevo');
  });
}
