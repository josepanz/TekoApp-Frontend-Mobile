# Estándar de documentación QA — TekoApp (Backend, Web, Mobile)

Pedido de José (2026-10-12): toda prueba que se ejecute (unitaria, funcional, smoke, e2e, TDD, flujos Maestro/Playwright)
queda documentada como un documento profesional de QA, dentro de la carpeta `test/` de cada repo.
Base: ISO/IEC/IEEE 29119-3 (plan, especificación de casos, informe de ejecución), simplificado.

## 1. Estructura por repo

```
test/qa/
  README.md                      # índice, cómo correr cada tipo de prueba y cómo regenerar los informes
  PLAN-DE-PRUEBAS.md             # alcance, niveles, entornos, criterios de entrada/salida, riesgos
  casos/
    CP-<MODULO>.md               # especificación de casos funcionales/e2e/smoke por módulo (M0..M11 del plan maestro)
  informes/
    AAAA-MM-DD_<tipo>_<rama-corta>.md   # un informe por ejecución real (unit | e2e | smoke | a11y | flujo)
  scripts/ (o en scripts/qa/)    # generador del informe a partir de la salida JSON del runner
```

Web: los tests unitarios siguen junto al código y los e2e en `e2e/`; la documentación QA va igual en `test/qa/`.

## 2. Especificación de caso (en `casos/CP-<MODULO>.md`)

| Campo | Contenido |
|---|---|
| ID | `CP-<REPO>-<MOD>-NNN` (REPO = BE, WEB o MOB; MOD = AUTH, LOC, PAY…) |
| Título | verbo + resultado ("Rechaza login con Basic Auth inválido") |
| Tipo / Nivel | unitaria · integración · funcional · smoke · e2e · a11y · regresión |
| Prioridad | P0–P3 (igual que el plan maestro) |
| Trazabilidad | requisito, spec openspec, hallazgo (F-/U-) o issue |
| Precondiciones | estado del entorno, usuario fixture y datos |
| Pasos | numerados y reproducibles a mano |
| Datos de prueba | valores concretos (sin secretos reales) |
| Resultado esperado | observable: status HTTP, texto en pantalla, estado en DB |
| Automatizado en | ruta del archivo de test + nombre del `it`/`test` |

## 3. Informe de ejecución (en `informes/`, generado y con resumen escrito a mano)

Encabezado: fecha y hora, repo, rama, commit (`git rev-parse --short HEAD`), entorno (local/compose e2e, versiones de
Node/Flutter/Docker), comando exacto, ejecutor (humano o agente y modelo).

Cuerpo:
1. Resumen: totales (pasaron / fallaron / omitidos), duración y cobertura si aplica.
2. Resultados por suite o módulo: tabla suite → casos → estado. Para unit, por archivo de spec; para e2e/smoke, por caso CP-.
3. Defectos encontrados: ID `DEF-<REPO>-NNN`, severidad, caso que lo detectó, repro y estado.
4. Desvíos y observaciones: flakies, timeouts, entorno y omitidos con su motivo.
5. Evidencia: rutas a artefactos (reporte HTML de Playwright, capturas o video de Maestro, lcov, logs).
6. Veredicto: APROBADO / APROBADO CON OBSERVACIONES / RECHAZADO, con su criterio.
7. **Logs de servicios** (obligatorio en e2e, smoke y flujo; agregado el 2026-10-13 a pedido de José). Cada corrida guarda en
   `test/qa/informes/artefactos/<corrida>/logs/` (gitignoreado) el stdout/stderr del backend (`e2e:serve` o la app in-process),
   del servidor Next (Web) y `docker compose -f docker-compose.e2e.yml logs` de cada contenedor. El informe resume, por
   servicio, el conteo de líneas `ERROR`/`FATAL`, respuestas 5xx, `UnhandledPromiseRejection`/excepciones no manejadas y `WARN`,
   con las primeras 10 líneas de error textuales. **Un 5xx o un error no manejado en los logs con todos los tests en verde
   impide el veredicto APROBADO**: se explica (esperado por un caso negativo, con su CP) o se registra como DEF.

La tabla de resultados se genera desde la salida JSON del runner, nunca a mano:
- Jest: `--json --outputFile`
- Vitest: `--reporter=json`
- Playwright: reporter `json`
- Flutter: `flutter test --machine`
- Maestro: `--format junit`

## 3.8 Validación visual (agregada el 2026-11-20 a pedido de José)

1. **Regresión visual**: `toHaveScreenshot` de Playwright contra el **fake-backend** (datos deterministas, así que las capturas son estables y sirven en CI). Una baseline por pantalla × viewport (390×844 móvil y 1440×900 escritorio) × tema (claro y oscuro). Se enmascaran fechas, ids y avatares. Umbral `maxDiffPixelRatio` ≤ 0.01. Las baselines se commitean en `e2e/visual/__screenshots__/` (solo Linux/Chromium del CI, o se documenta con qué se generaron).
2. **Capturas de evidencia** en cada corrida e2e real: `page.screenshot({ fullPage: true })` por pantalla visitada, en `test/qa/informes/artefactos/<corrida>/screens/` (gitignoreado).
3. **Revisión UI/UX** del orquestador sobre las capturas, con el checklist del plan maestro §6.3 y las referencias §6.1. Los hallazgos van como `UI-<REPO>-NNN` con severidad, captura y propuesta, en una sección "Revisión visual" del informe.
4. Un cambio visual intencional actualiza la baseline (`--update-snapshots`) **en el mismo commit**, con la razón en el mensaje.

## 4. Encabezado en cada archivo de test nuevo o modificado

Bloque de comentario al inicio del archivo (y un comentario por caso cuando el `it` no se explica solo):

```
/**
 * Suite: <qué cubre>
 * Casos: CP-BE-LOC-001..004 (ver test/qa/casos/CP-LOC.md)
 * Tipo: unitaria | integración | e2e | smoke   Prioridad: P1
 * Precondiciones: <mocks / stack e2e / fixtures>
 * Trazabilidad: <hallazgo / spec>
 */
```

En Dart se usa `///`/`//` con el mismo contenido. No hace falta retroadaptar los tests viejos en masa: se documentan al
tocarlos. El inventario por suite del informe sí cubre todo.
