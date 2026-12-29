// Suite: nombre del repositorio en el informe QA (tool/qa_repo.dart)
// Tipo: unitaria   Prioridad: P2
// Precondiciones: ninguna (URL y pubspec de ejemplo en memoria)
// Trazabilidad: openspec/ecosystem/qa-doc-standard.md §3 (campo Repo)
import 'package:flutter_test/flutter_test.dart';

import '../../tool/qa_repo.dart';

void main() {
  group('repoName', () {
    test('toma el nombre del remoto git, por https o ssh', () {
      for (final url in [
        'https://github.com/org/Mi-Repo.git',
        'https://github.com/org/Mi-Repo/',
        'git@github.com:org/Mi-Repo.git',
      ]) {
        // Arrange & Act
        final name = repoName(remoteUrl: url, pubspec: 'name: otra_app');

        // Assert
        expect(name, 'Mi-Repo', reason: url);
      }
    });

    test('sin remoto usa el name del pubspec', () {
      // Arrange
      const pubspec = 'name: mi_app\r\nversion: 1.0.0\r\n';

      // Act
      final name = repoName(remoteUrl: '', pubspec: pubspec);

      // Assert
      expect(name, 'mi_app');
    });

    test('sin remoto ni name devuelve n/d', () {
      // Arrange & Act
      final name = repoName(remoteUrl: 'n/d', pubspec: '');

      // Assert
      expect(name, 'n/d');
    });
  });
}
