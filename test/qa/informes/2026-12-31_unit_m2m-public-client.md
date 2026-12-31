# Informe de ejecución QA — unit — m2m-public-client

| Campo | Valor |
|---|---|
| Fecha y hora | 2026-12-31 01:02 |
| Repo | TekoApp-Frontend-Mobile |
| Rama | `feat/m2m-public-client` |
| Commit | `16bacdf` (base de la ejecución) |
| Entorno | local (windows), flutter test sobre VM; Dio mockeado; Flutter 3.44.8 |
| Comando | `flutter test --machine --coverage > build/qa/unit.jsonl; dart run tool/qa_report.dart build/qa/unit.jsonl unit` |
| Ejecutor | ejecución local automatizada |

> Tablas generadas por `tool/qa_report.dart` desde la salida JSON
> de `flutter test --machine`. Las secciones 3, 4 y 6 se completan a mano.

## 1. Resumen

| Total | Pasaron | Fallaron | Omitidos | Duración | Cobertura |
|---:|---:|---:|---:|---:|---|
| 8 | 8 | 0 | 0 | 101.5s | 8056 / 9927 líneas = 81.2 % |

Resultado global del runner: sin evento done.

## 2. Resultados por área / feature

| Área / feature | Archivos | Casos | Pasaron | Fallaron | Omitidos | Estado |
|---|---:|---:|---:|---:|---:|---|
| `test` | 1 | 8 | 8 | 0 | 0 | OK |

### Inventario por archivo de test

| Archivo | Casos | Pasaron | Fallaron | Omitidos | Estado |
|---|---:|---:|---:|---:|---|
| `test/app_redirect_test.dart` | 8 | 8 | 0 | 0 | OK |

### Casos fallidos

Ninguno.

### Casos omitidos

Ninguno.

### Cobertura por directorio de `lib/`

| Directorio | Líneas cubiertas | Instrumentadas | % |
|---|---:|---:|---:|
| `lib/app.dart` | 65 | 97 | 67.0 |
| `lib/core/api_client` | 118 | 123 | 95.9 |
| `lib/core/auth` | 135 | 148 | 91.2 |
| `lib/core/captcha` | 128 | 156 | 82.1 |
| `lib/core/config` | 0 | 4 | 0.0 |
| `lib/core/locale` | 11 | 11 | 100.0 |
| `lib/core/location` | 6 | 25 | 24.0 |
| `lib/core/mode` | 1 | 1 | 100.0 |
| `lib/core/realtime` | 174 | 195 | 89.2 |
| `lib/core/theme` | 44 | 50 | 88.0 |
| `lib/core/update` | 177 | 212 | 83.5 |
| `lib/design_system` | 1 | 2 | 50.0 |
| `lib/features/account_deletion` | 185 | 195 | 94.9 |
| `lib/features/ai_disclosures` | 56 | 60 | 93.3 |
| `lib/features/auth` | 1206 | 1233 | 97.8 |
| `lib/features/budgets` | 312 | 399 | 78.2 |
| `lib/features/categories` | 44 | 49 | 89.8 |
| `lib/features/contracts` | 284 | 325 | 87.4 |
| `lib/features/home` | 112 | 117 | 95.7 |
| `lib/features/legal_consents` | 308 | 362 | 85.1 |
| `lib/features/locations` | 248 | 252 | 98.4 |
| `lib/features/notifications` | 99 | 142 | 69.7 |
| `lib/features/payment_disputes` | 285 | 305 | 93.4 |
| `lib/features/payments` | 996 | 1087 | 91.6 |
| `lib/features/professional_documents` | 217 | 363 | 59.8 |
| `lib/features/professional_portfolio` | 156 | 315 | 49.5 |
| `lib/features/professional_profile` | 258 | 290 | 89.0 |
| `lib/features/profile` | 231 | 276 | 83.7 |
| `lib/features/promotions` | 73 | 79 | 92.4 |
| `lib/features/ratings` | 247 | 265 | 93.2 |
| `lib/features/service_progress` | 194 | 283 | 68.6 |
| `lib/features/services` | 722 | 800 | 90.3 |
| `lib/l10n` | 658 | 1387 | 47.4 |
| `lib/shared/widgets` | 305 | 319 | 95.6 |

## 3. Defectos encontrados

<!-- MANUAL: DEF-MOB-NNN, severidad, caso, repro, estado -->

## 4. Desvíos y observaciones

<!-- MANUAL: flakies, timeouts, entorno, omitidos con motivo -->

## 5. Evidencia

- Salida cruda: `build/qa/unit.jsonl` (no se commitea).
- Cobertura: `coverage/lcov.info` (no se commitea).

## 6. Veredicto

<!-- MANUAL: APROBADO / APROBADO CON OBSERVACIONES / RECHAZADO + criterio -->
