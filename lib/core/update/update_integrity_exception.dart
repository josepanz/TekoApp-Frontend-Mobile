enum UpdateIntegrityFailure {
  /// El release no publica el `.sha256`, o su contenido no es un hash válido.
  missingChecksum,

  /// El APK descargado no coincide con el hash publicado.
  checksumMismatch,

  /// La URL (o una redirección) apunta fuera de los hosts esperados.
  untrustedUrl,
}

/// La actualización descargada no se puede dar por buena: no se instala.
class UpdateIntegrityException implements Exception {
  const UpdateIntegrityException(this.failure);

  final UpdateIntegrityFailure failure;

  @override
  String toString() => 'UpdateIntegrityException(${failure.name})';
}
