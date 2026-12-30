// Suite: User-Agent de la app
// Casos: CP-MOB-AUTH-027 (ver test/qa/casos/CP-AUTH.md)
// Tipo: unitaria   Prioridad: P1
// Precondiciones: adaptador HTTP falso; sin canales de plataforma
// Trazabilidad: AUTH-1 sesiones por dispositivo; specs/auth-and-session.md

import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekoapp_mobile/core/api_client/user_agent_interceptor.dart';
import 'package:tekoapp_mobile/features/auth/models/device_description.dart';

class _RecordingAdapter implements HttpClientAdapter {
  final userAgents = <Object?>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    userAgents.add(options.headers['User-Agent']);
    return ResponseBody.fromString('', 204);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  Future<List<Object?>> send(UserAgentInterceptor interceptor) async {
    final adapter = _RecordingAdapter();
    final dio = Dio()
      ..httpClientAdapter = adapter
      ..interceptors.add(interceptor);
    await dio.get<dynamic>('http://localhost/a');
    await dio.post<dynamic>('http://localhost/b');
    return adapter.userAgents;
  }

  test('arma el User-Agent con versión y sistema, sin caracteres inválidos',
      () {
    expect(
      buildUserAgent(
        appVersion: '1.3.0',
        operatingSystem: 'ios',
        operatingSystemVersion: 'Version 17.5 (Build 21F79); ñ\n',
      ),
      'TekoApp/1.3.0 (iOS Version 17.5 Build 21F79)',
    );
    expect(
      buildUserAgent(
        appVersion: null,
        operatingSystem: 'android',
        operatingSystemVersion: '',
      ),
      'TekoApp (Android)',
    );
  });

  test('lo manda en cada request y lee la versión una sola vez', () async {
    var reads = 0;

    final sent = await send(
      UserAgentInterceptor(
        readAppVersion: () async {
          reads++;
          return '9.9.9';
        },
      ),
    );

    expect(sent, hasLength(2));
    expect(sent.first, startsWith('TekoApp/9.9.9 ('));
    expect(sent.last, sent.first);
    expect(reads, 1);
    expect(describeUserAgent(sent.first! as String).isApp, isTrue);
  });

  test('sin versión disponible igual se identifica', () async {
    final sent = await send(
      UserAgentInterceptor(
        readAppVersion: () async => throw StateError('sin plataforma'),
      ),
    );

    expect(sent.first, startsWith('TekoApp ('));
  });
}
