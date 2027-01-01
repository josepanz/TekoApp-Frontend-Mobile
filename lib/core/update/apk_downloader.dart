import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';

import 'release_url_policy.dart';
import 'update_integrity_exception.dart';

/// Descarga el APK a un directorio de CACHÉ propio de la app (`getApplicationCacheDirectory`,
/// mapea a `context.cacheDir` en Android) — `open_filex` (usado en `ApkInstaller`) trae su propio
/// `FileProvider` con un `cache-path` que ya cubre este directorio, así que no hace falta declarar
/// uno propio en el manifest (verificado leyendo el manifest/paths que empaqueta el plugin, antes
/// de agregar uno duplicado — ver `openspec/decisions.md`).
///
/// Solo devuelve una ruta si el SHA-256 del archivo coincide con el publicado en el release; en
/// cualquier otro caso borra lo descargado y lanza.
class ApkDownloader {
  ApkDownloader({
    Dio? dio,
    Future<Directory> Function()? cacheDirectory,
  })  : _dio = dio ?? Dio(),
        _cacheDirectory = cacheDirectory ?? getApplicationCacheDirectory;

  static const _maxRedirects = 5;
  static final _sha256Pattern = RegExp(r'^[0-9a-f]{64}$');

  final Dio _dio;
  final Future<Directory> Function() _cacheDirectory;

  Future<String> download(
    String url,
    String sha256Url, {
    void Function(int received, int total)? onProgress,
  }) async {
    final dir = await _cacheDirectory();
    final file = File('${dir.path}/update.apk');
    await _deleteIfExists(file);

    if (sha256Url.isEmpty) {
      throw const UpdateIntegrityException(
        UpdateIntegrityFailure.missingChecksum,
      );
    }
    // Las dos URLs se validan antes de pedir nada.
    for (final source in [url, sha256Url]) {
      if (!ReleaseUrlPolicy.isAllowedSource(Uri.parse(source))) {
        throw const UpdateIntegrityException(
          UpdateIntegrityFailure.untrustedUrl,
        );
      }
    }

    final expectedHash = await _fetchExpectedHash(sha256Url);
    try {
      await _saveTo(file, url, onProgress);
      final actualHash = await sha256.bind(file.openRead()).first;
      if (actualHash.toString() != expectedHash) {
        throw const UpdateIntegrityException(
          UpdateIntegrityFailure.checksumMismatch,
        );
      }
      return file.path;
    } catch (_) {
      await _deleteIfExists(file);
      rethrow;
    }
  }

  /// Formato de `sha256sum`: `<hash>  <archivo>`.
  Future<String> _fetchExpectedHash(String sha256Url) async {
    const missing = UpdateIntegrityException(
      UpdateIntegrityFailure.missingChecksum,
    );
    final body = await _get(sha256Url);
    final bytes = <int>[];
    await for (final chunk in body.stream) {
      bytes.addAll(chunk);
      if (bytes.length > 1024) throw missing;
    }

    final hash = String.fromCharCodes(bytes).trim().split(RegExp(r'\s+')).first;
    final normalized = hash.toLowerCase();
    if (!_sha256Pattern.hasMatch(normalized)) throw missing;
    return normalized;
  }

  Future<void> _saveTo(
    File file,
    String url,
    void Function(int received, int total)? onProgress,
  ) async {
    final body = await _get(url);
    final total = body.contentLength;
    var received = 0;
    final sink = file.openWrite();
    try {
      await for (final chunk in body.stream) {
        sink.add(chunk);
        received += chunk.length;
        onProgress?.call(received, total);
      }
    } finally {
      await sink.close();
    }
  }

  /// Sigue las redirecciones a mano para validar cada destino ANTES de pedirlo.
  Future<ResponseBody> _get(String url) async {
    const untrusted = UpdateIntegrityException(
      UpdateIntegrityFailure.untrustedUrl,
    );
    var uri = Uri.parse(url);

    for (var redirects = 0; redirects <= _maxRedirects; redirects++) {
      final response = await _dio.getUri<ResponseBody>(
        uri,
        options: Options(
          responseType: ResponseType.stream,
          followRedirects: false,
          validateStatus: (status) => status != null && status < 400,
        ),
      );
      final body = response.data!;
      final status = response.statusCode!;
      if (status < 300) return body;

      await body.stream.drain<void>();
      final location = response.headers.value('location');
      if (location == null) throw untrusted;
      uri = uri.resolve(location);
      if (!ReleaseUrlPolicy.isAllowedRedirect(uri)) throw untrusted;
    }
    throw untrusted;
  }

  Future<void> _deleteIfExists(File file) async {
    if (await file.exists()) await file.delete();
  }
}
