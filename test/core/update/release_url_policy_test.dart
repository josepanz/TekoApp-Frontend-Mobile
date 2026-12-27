import 'package:flutter_test/flutter_test.dart';
import 'package:tekoapp_mobile/core/update/release_url_policy.dart';

const _source = 'https://github.com/josepanz/TekoApp-Frontend-Mobile'
    '/releases/download/v1.0.0/app.apk';

void main() {
  test('acepta como origen un asset de release del repo por https', () {
    // Arrange
    final uri = Uri.parse(_source);

    // Act
    final allowed = ReleaseUrlPolicy.isAllowedSource(uri);

    // Assert
    expect(allowed, isTrue);
  });

  test('rechaza como origen otros repos, hosts, esquemas o rutas', () {
    // Arrange
    const rejected = [
      'http://github.com/josepanz/TekoApp-Frontend-Mobile/releases/download/v1/a.apk',
      'https://github.com/otro/repo/releases/download/v1/a.apk',
      'https://github.com.ejemplo.com/josepanz/TekoApp-Frontend-Mobile/releases/download/v1/a.apk',
      'https://usuario@github.com/josepanz/TekoApp-Frontend-Mobile/releases/download/v1/a.apk',
      'https://github.com:8443/josepanz/TekoApp-Frontend-Mobile/releases/download/v1/a.apk',
      'https://github.com/josepanz/TekoApp-Frontend-Mobile/releases/download/../../../otro/a.apk',
      'https://objects.githubusercontent.com/a.apk',
    ];

    // Act
    final allowed = rejected
        .where((url) => ReleaseUrlPolicy.isAllowedSource(Uri.parse(url)))
        .toList();

    // Assert
    expect(allowed, isEmpty);
  });

  test('acepta redirecciones a los hosts de assets de GitHub', () {
    // Arrange
    const urls = [
      'https://objects.githubusercontent.com/x?sig=1',
      'https://release-assets.githubusercontent.com/x?sig=1',
    ];

    // Act
    final results = urls
        .map((url) => ReleaseUrlPolicy.isAllowedRedirect(Uri.parse(url)))
        .toList();

    // Assert
    expect(results, everyElement(isTrue));
  });

  test('rechaza redirecciones a otros hosts o sin https', () {
    // Arrange
    const urls = [
      'https://ejemplo.com/a.apk',
      'http://objects.githubusercontent.com/a.apk',
      'https://raw.githubusercontent.com/otro/repo/a.apk',
    ];

    // Act
    final results = urls
        .map((url) => ReleaseUrlPolicy.isAllowedRedirect(Uri.parse(url)))
        .toList();

    // Assert
    expect(results, everyElement(isFalse));
  });
}
