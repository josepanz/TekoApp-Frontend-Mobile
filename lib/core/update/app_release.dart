import 'package:pub_semver/pub_semver.dart';

/// Release de GitHub que aplica al ambiente actual — ver
/// `openspec/specs/app-version-update.md`. `version` viene del `tag_name` sin el prefijo `v`,
/// parseado con semver real (nunca comparación de strings, ver `EnvironmentReleaseMatcher`).
class AppRelease {
  const AppRelease({
    required this.tagName,
    required this.version,
    required this.apkDownloadUrl,
    required this.notes,
    this.sha256Url = '',
  });

  final String tagName;
  final Version version;
  final String apkDownloadUrl;
  final String notes;

  /// Asset `<apk>.sha256` del mismo release; vacío si no se publicó (la instalación se rechaza).
  final String sha256Url;

  bool get hasDownloadableApk => apkDownloadUrl.isNotEmpty;

  /// El único asset instalable directo en Android — ver "Selección del asset a descargar" en la
  /// spec. Si no existe, `apkDownloadUrl` queda vacío y `hasDownloadableApk` es `false`.
  factory AppRelease.fromGitHubJson(Map<String, dynamic> json) {
    final tagName = json['tag_name'] as String;
    final versionString =
        tagName.startsWith('v') ? tagName.substring(1) : tagName;
    final assets = (json['assets'] as List<dynamic>?) ?? [];
    final expectedAssetName = 'tekoapp-mobile-$tagName.apk';
    String assetUrl(String name) {
      final matches = assets
          .cast<Map<String, dynamic>>()
          .where((asset) => asset['name'] == name);
      return matches.isEmpty
          ? ''
          : matches.first['browser_download_url'] as String;
    }

    return AppRelease(
      tagName: tagName,
      version: Version.parse(versionString),
      apkDownloadUrl: assetUrl(expectedAssetName),
      sha256Url: assetUrl('$expectedAssetName.sha256'),
      notes: json['body'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'tagName': tagName,
        'version': version.toString(),
        'apkDownloadUrl': apkDownloadUrl,
        'notes': notes,
        'sha256Url': sha256Url,
      };

  factory AppRelease.fromJson(Map<String, dynamic> json) => AppRelease(
        tagName: json['tagName'] as String,
        version: Version.parse(json['version'] as String),
        apkDownloadUrl: json['apkDownloadUrl'] as String,
        notes: json['notes'] as String,
        // Un caché escrito por una versión anterior no trae la clave.
        sha256Url: json['sha256Url'] as String? ?? '',
      );
}
