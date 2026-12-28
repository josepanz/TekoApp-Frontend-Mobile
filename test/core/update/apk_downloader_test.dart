import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tekoapp_mobile/core/update/apk_downloader.dart';
import 'package:tekoapp_mobile/core/update/update_integrity_exception.dart';

const _base = 'https://github.com/josepanz/TekoApp-Frontend-Mobile'
    '/releases/download/v1.0.0';
const _apkUrl = '$_base/app.apk';
const _shaUrl = '$_base/app.apk.sha256';
const _cdnUrl = 'https://release-assets.githubusercontent.com/app.apk';

final _apkBytes = utf8.encode('contenido del apk');
final _apkHash = sha256.convert(_apkBytes).toString();

class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.routes);

  final Map<String, ResponseBody Function()> routes;
  final requested = <String>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    final url = options.uri.toString();
    requested.add(url);
    final route = routes[url];
    return route == null ? ResponseBody.fromString('', 404) : route();
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _ok(List<int> bytes) =>
    ResponseBody.fromBytes(bytes, HttpStatus.ok);

ResponseBody _redirect(String location) => ResponseBody.fromString(
      '',
      HttpStatus.found,
      headers: {
        'location': [location],
      },
    );

void main() {
  late Directory cacheDir;

  setUp(() {
    cacheDir = Directory.systemTemp.createTempSync('apk_downloader_test');
  });

  tearDown(() => cacheDir.deleteSync(recursive: true));

  ApkDownloader downloaderWith(_FakeAdapter adapter) => ApkDownloader(
        dio: Dio()..httpClientAdapter = adapter,
        cacheDirectory: () async => cacheDir,
      );

  Matcher failsWith(UpdateIntegrityFailure failure) => throwsA(
        isA<UpdateIntegrityException>()
            .having((e) => e.failure, 'failure', failure),
      );

  test('devuelve la ruta del APK cuando el hash coincide', () async {
    // Arrange
    final adapter = _FakeAdapter({
      _shaUrl: () => _ok(utf8.encode('$_apkHash  app.apk\n')),
      _apkUrl: () => _redirect(_cdnUrl),
      _cdnUrl: () => _ok(_apkBytes),
    });

    // Act
    final path = await downloaderWith(adapter).download(_apkUrl, _shaUrl);

    // Assert
    expect(File(path).readAsBytesSync(), _apkBytes);
  });

  test('borra el archivo y falla cuando el hash no coincide', () async {
    // Arrange
    final adapter = _FakeAdapter({
      _shaUrl: () => _ok(utf8.encode('${'0' * 64}  app.apk\n')),
      _apkUrl: () => _ok(_apkBytes),
    });

    // Act
    final result = downloaderWith(adapter).download(_apkUrl, _shaUrl);

    // Assert
    await expectLater(
      result,
      failsWith(UpdateIntegrityFailure.checksumMismatch),
    );
    expect(cacheDir.listSync(), isEmpty);
  });

  test('no descarga el APK cuando el release no publica el .sha256', () async {
    // Arrange
    final adapter = _FakeAdapter({_apkUrl: () => _ok(_apkBytes)});

    // Act
    final result = downloaderWith(adapter).download(_apkUrl, '');

    // Assert
    await expectLater(
      result,
      failsWith(UpdateIntegrityFailure.missingChecksum),
    );
    expect(adapter.requested, isEmpty);
  });

  test('falla sin bajar el APK cuando el .sha256 no es un hash', () async {
    // Arrange
    final adapter = _FakeAdapter({
      _shaUrl: () => _ok(utf8.encode('no es un hash')),
      _apkUrl: () => _ok(_apkBytes),
    });

    // Act
    final result = downloaderWith(adapter).download(_apkUrl, _shaUrl);

    // Assert
    await expectLater(
      result,
      failsWith(UpdateIntegrityFailure.missingChecksum),
    );
    expect(adapter.requested, [_shaUrl]);
  });

  test('no pide nada a un host no permitido', () async {
    // Arrange
    final adapter = _FakeAdapter({});

    // Act
    final result = downloaderWith(adapter)
        .download('https://ejemplo.com/app.apk', _shaUrl);

    // Assert
    await expectLater(result, failsWith(UpdateIntegrityFailure.untrustedUrl));
    expect(adapter.requested, isEmpty);
  });

  test('no sigue una redirección hacia un host no permitido', () async {
    // Arrange
    final adapter = _FakeAdapter({
      _shaUrl: () => _ok(utf8.encode(_apkHash)),
      _apkUrl: () => _redirect('https://ejemplo.com/app.apk'),
    });

    // Act
    final result = downloaderWith(adapter).download(_apkUrl, _shaUrl);

    // Assert
    await expectLater(result, failsWith(UpdateIntegrityFailure.untrustedUrl));
    expect(adapter.requested, isNot(contains('https://ejemplo.com/app.apk')));
    expect(cacheDir.listSync(), isEmpty);
  });
}
