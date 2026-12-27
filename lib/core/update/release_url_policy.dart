/// De dónde se puede bajar una actualización — ver `openspec/specs/app-version-update.md`.
class ReleaseUrlPolicy {
  ReleaseUrlPolicy._();

  static const repository = 'josepanz/TekoApp-Frontend-Mobile';

  static const _assetHosts = {
    'objects.githubusercontent.com',
    'release-assets.githubusercontent.com',
  };

  /// URL inicial: solo un asset de release de este repo. `Uri.parse` ya resuelve los `..`.
  static bool isAllowedSource(Uri uri) =>
      _isPlainHttps(uri) &&
      uri.host == 'github.com' &&
      uri.path.startsWith('/$repository/releases/download/');

  /// GitHub redirige la descarga de un asset a su CDN.
  static bool isAllowedRedirect(Uri uri) =>
      isAllowedSource(uri) ||
      (_isPlainHttps(uri) && _assetHosts.contains(uri.host));

  static bool _isPlainHttps(Uri uri) =>
      uri.scheme == 'https' && uri.userInfo.isEmpty && uri.port == 443;
}
