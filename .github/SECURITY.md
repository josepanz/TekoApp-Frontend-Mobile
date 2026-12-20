# Política de seguridad

## Reportar una vulnerabilidad

**No abras un issue público** para reportar vulnerabilidades.

Usá el reporte privado de GitHub: pestaña **Security** → **Report a vulnerability** del repositorio. Si no está disponible, contactá al mantenedor en https://github.com/josepanz.

Incluí, si es posible:

- descripción y tipo de vulnerabilidad (inyección, bypass de autorización, IDOR, exposición de datos, etc.);
- pasos para reproducirla y endpoint, pantalla o archivo afectado;
- impacto estimado.

## Qué esperar

- Acuse de recibo en un plazo de 5 días hábiles.
- Evaluación y plan de corrección comunicados al reportante.
- Divulgación coordinada después de publicar la corrección.

## Alcance

Rama `develop` y la última versión publicada. Las credenciales nunca se versionan: si encontrás un secreto en el historial, reportalo por este mismo canal.

## Controles automáticos

- **Análisis estático**: CodeQL (workflows y código nativo Android), Semgrep con reglas propias
  en `.semgrep/` (logs de datos sensibles, `http://`, certificados sin validar, tokens fuera de
  `flutter_secure_storage`).
- **Dependencias**: Trivy y osv-scanner sobre `pubspec.lock`; Dependabot semanal.
- **Secretos**: gitleaks sobre toda la historia en cada push/PR. Nunca se versionan
  `dart_defines*.json` reales ni `key.properties`/keystores (ver `.gitignore`).
- **Cadena de suministro**: acciones fijadas por SHA, `permissions:` mínimos y SBOM CycloneDX
  adjunto a cada release.
- **App Android**: sin backups (`allowBackup=false`), tráfico solo HTTPS en release
  (`network_security_config`) y release ofuscado (`--obfuscate --split-debug-info`).

Para suprimir un hallazgo de una herramienta: justificación escrita junto a la supresión
(`# nosemgrep: <regla>` con motivo, `.trivyignore` o allowlist de `.gitleaks.toml`) y revisión
en el PR.
