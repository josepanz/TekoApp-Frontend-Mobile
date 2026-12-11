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
