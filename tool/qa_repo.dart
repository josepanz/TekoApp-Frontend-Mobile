// Nombre del repositorio para el informe QA. No se usa el nombre de la carpeta: en un
// worktree es el de la carpeta de trabajo, no el del repo. Dart puro, sin dependencias.

/// Nombre tomado de la URL del remoto git; sin remoto, el `name` del pubspec.
String repoName({required String remoteUrl, required String pubspec}) {
  final fromRemote =
      RegExp(r'[/:]([^/:]+?)(?:\.git)?/?$').firstMatch(remoteUrl.trim());
  if (fromRemote != null && remoteUrl.trim() != 'n/d') {
    return fromRemote.group(1)!;
  }
  final fromPubspec =
      RegExp(r'^name:\s*([^\s#]+)', multiLine: true).firstMatch(pubspec);
  return fromPubspec?.group(1) ?? 'n/d';
}
