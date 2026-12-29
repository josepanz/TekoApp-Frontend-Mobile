# TekoApp — Plan maestro E2E real (frontend ↔ backend) + auditoría de ingeniería y UI/UX

Fecha: 2026-10-12 · Orquestador: Opus · Ejecutores: Sonnet (infra/código/fixes) y Haiku (flujos declarativos, capturas, checklists, docs).

Complementa (no reemplaza) los planes por tier ya existentes:
`TekoApp-Backend/openspec/specs/e2e-test-plan.md`, `TekoApp-Frontend-Web/openspec/specs/e2e-test-plan.md`,
`TekoApp-Frontend-Mobile/openspec/specs/e2e-test-plan.md`. Esos son **funcionales con mocks**
(Web → `e2e/fake-backend`, Mobile → Dio mockeado, Backend → solo health). **Hoy no existe ninguna prueba
contra el backend real.** Este documento cubre ese hueco, el cruce entre clientes y la auditoría de calidad.

> **Estado al 2026-12-11:** W0, W1, W2 y W3 mergeadas (W3: BE #55, Web #39, Mobile #86); W4–W7 pendientes. Resultados y defectos corregidos: [`current-state.md`](current-state.md). Estándar de
> los informes: [`qa-doc-standard.md`](qa-doc-standard.md). Pasarela: [`dinelco-checkout-spec.md`](dinelco-checkout-spec.md).

---

## 0. Estado verificado (2026-10-12)

| Repo | Stack | Rama / estado | Tests hoy | Hueco E2E |
|---|---|---|---|---|
| Backend | NestJS 10, Prisma 6 (Postgres, 47 modelos), Mongo (geo logs), Redis (rate-limit, Bull), S3/MinIO, Stripe, FCM, socket.io. ~216 endpoints en 35 dominios, RBAC por permisos, prefijo `/tekoapp-backend/api/v1` | `fix/qa-github-success-graphql-crash`, limpio | ~140 unit, umbral de cobertura 80/70; e2e = solo health mockeado; CI no corre e2e | sin supertest contra DB real |
| Web | Next 16 App Router, React 19, TanStack Query/Table, shadcn + base-ui, Tailwind 4, BFF `/api/backend/[...path]`, JWT en cookie | `fix/master-release-trigger`, limpio | ~100 vitest+msw, Playwright 7 specs **contra fake-backend** | sin Playwright contra backend real |
| Mobile | **Flutter** 3 (Riverpod, go_router, dio, socket_io, FCM), una sola app con modo cliente/profesional | `promote/master-2026-09`, limpio | ~131 flutter_test; `integration_test/` vacío | sin pruebas en dispositivo ni contra backend |

Riesgos ya conocidos que **deben** convertirse en casos de prueba (ver M-IDs abajo):
- `tracking` controller sin guards; catálogos públicos sin guards (confirmar si es intencional).
- Consentimiento `USER_CONTENT_LIABILITY` no exigido en ninguna ruta (cerrado 2026-12-21: se exige por defecto al crear servicios y calificaciones).
- `TaxConfig` vacío → IVA 0.
- Rol `compliance` ausente del seed.
- Las colas de revisión nunca se probaron con los 3 repos juntos (`PENDING.md` de Web).
- El secret de Basic Auth de Mobile va en dart-define y se puede extraer del binario.
- Rate-limit Redis → 429 en corridas masivas.
- Cold start de Render.

---

## 1. Principios

1. **Entorno aislado y descartable.** Nunca correr E2E contra Supabase compartido (tiene datos reales).
   El stack se levanta con `docker compose` local, se siembra y se destruye.
2. **Bloqueante primero y solo.** M0 (entorno) y M1 (auth) congelan todo lo demás hasta cerrar.
3. **Una sesión por workflow, un agente Sonnet por repo.** Opus valida contra el código (`git show --stat`,
   grep, reportes de Playwright o Maestro), nunca contra lo que dice el agente.
4. **Datos por API, no por DB.** Cada suite arma sus precondiciones con llamadas HTTP (fixtures de API),
   así el test también valida el contrato. Seed solo para catálogos, roles y el admin.
5. **Un flujo representativo por dominio.** Profundidad en dinero, auth y concurrencia; amplitud en el resto.
6. **Evidencia o no pasó.** Cada módulo cierra con artefactos: reporte HTML de Playwright, capturas o video
   de Maestro, salida de jest y métricas.

---

## 2. Herramientas por capa (decisión)

| Capa | Herramienta | Por qué | Quién la escribe |
|---|---|---|---|
| Backend API | Jest + supertest contra el stack de compose (`test/e2e-real/`, config `jest-e2e-real.json`) | Mismo runner del repo, sin dependencia nueva | Sonnet |
| Web ↔ Backend | Playwright, **proyecto nuevo** `playwright.real.config.ts` (webServer = Next standalone + backend real). Se reutilizan los specs actuales vía fixtures; el fake-backend queda para CI rápido | El BFF y las cookies solo se prueban de verdad con el backend real | Sonnet (infra), Haiku (specs simples con page objects ya hechos) |
| Mobile ↔ Backend | **Maestro** (flujos YAML) sobre emulador Android → `API_BASE_URL=http://10.0.2.2:3000/...`. `integration_test` solo si Maestro no alcanza (GPS mock, socket) | El YAML es barato y lo escribe bien Haiku; da capturas y video nativos | Haiku (flujos), Sonnet (infra, `testID`/`Semantics` faltantes) |
| Cross-client | Orquestador Node (`e2e-cross/`) que corre Playwright y Maestro en secuencia sobre el mismo stack, compartiendo un `run-context.json` (ids creados) | Es el único lugar donde se prueba "cliente en Mobile → profesional en Web → admin en Web" | Sonnet |
| Performance | k6 (API, carga ligera), Lighthouse CI + `@next/bundle-analyzer` (Web), Flutter DevTools / `flutter drive --profile` (frames), `EXPLAIN ANALYZE` (Postgres) | Mediciones baratas y reproducibles | Sonnet corre, Opus analiza |
| a11y | `@axe-core/playwright` en cada página de Web; Maestro `assertVisible` por label + Accessibility Scanner en Android | La a11y de Mobile hoy es baja (~15 usos de Semantics) | Haiku |
| Visual | Capturas de Playwright y Maestro por pantalla, en claro/oscuro, mobile/desktop → `artifacts/ui/<modulo>/` | Insumo para la auditoría UI/UX (§6) | Haiku captura, Opus audita |

---

## 3. Módulos, dependencias y prioridad

Prioridad: **P0** bloquea todo · **P1** dinero y core del negocio · **P2** confianza y operación · **P3** secundarios.

```
M0 Entorno ─► M1 Auth/Sesión ─► M2 Catálogos ─► M3 Onboarding profesional ─► M4 Marketplace ─► M5 Presupuesto+Contrato ─► M6 Pagos ─► M7 Ratings/Tips/Disputas
                    │                                                         └─► M8 Tracking en vivo + Bitácora
                    └─► M9 Cumplimiento (consents, IA, eliminación de cuenta)   (paralelo desde M1)
                    └─► M10 Admin backoffice (colas, roles, auditoría)          (paralelo desde M3)
                    └─► M11 Notificaciones (push/email)                         (paralelo desde M4)
```

| ID | Módulo | Prio | Clientes | Casos clave (además de los tiers existentes) | Trampas conocidas |
|---|---|---|---|---|---|
| **M0** | Entorno E2E | P0 | — | `docker-compose.e2e.yml` (pg, mongo, redis, minio, backend). Seed con roles **incluido `compliance`**, clientes `web`/`mobile`, admin y catálogos. Usuarios fixture: `admin`, `cliente_a`, `cliente_b`, `pro_aprobado`, `pro_pendiente`. Stripe en modo test. FCM, email y Twilio en stub o captura (MailHog). Rate-limit relajado vía env **solo** en e2e. Healthcheck antes de correr. Script único `e2e:up / e2e:seed / e2e:down` | No apuntar nunca a Supabase. Claves RSA de test generadas en el arranque, sin commitear |
| **M1** | Auth y sesión | P0 | B, W, M | nonce + RSA → login; refresh en 401 sin loop (W: cookie BFF, M: interceptor dio); logout invalida; Basic Auth inválido → 401; usuario sin permiso → 403 **renderizado como pantalla y no como crash**; cambio de modo cliente/pro en Mobile; sesión expirada en medio de un formulario | En Web el JWT vive en una cookie httpOnly: verificar que nunca aparezca en JS |
| **M2** | Catálogos | P0 | B, W(admin), M | categorías CRUD admin (W) → visibles en Mobile home; service-types; países, monedas e idiomas públicos; `TaxConfig` sin fila → fallback documentado | Endpoints públicos sin guard: confirmar la intención y documentarla |
| **M3** | Onboarding profesional | P1 | M → W(admin) → M | cliente se postula en Mobile → sube documentos (presigned a MinIO) → admin aprueba o rechaza con motivo en Web → Mobile refleja el estado; portafolio con `isVisible:false` ausente del endpoint público; expiración de documento (job) | Las colas de revisión nunca se probaron con 3 repos (PENDING) |
| **M4** | Marketplace (servicios) | P1 | M(cliente) ↔ W/M(pro) | solicitar → pro acepta o rechaza → `IN_PROGRESS` → `COMPLETED`/`CANCELLED`; **dos aceptaciones concurrentes → solo una gana (409)**; transición inválida → 409/422 con mensaje i18n | Naming `serviceRequestId` = `serviceId` (bug histórico) |
| **M5** | Presupuesto + contrato | P1 | pro arma (M o W) → cliente compara (M) → contrato firmado | multi-opción, `finalAmount` sin tarifa por hora, firma secuencial de 5 estados, PDF descargable y legible | Texto legal placeholder: marcarlo como **bloqueante de producción**, no de test |
| **M6** | Pagos y promos | P1 | M(cliente), W(cliente/admin) | alta de método (tarjeta de test Stripe), no se puede borrar el último método activo, pagar con promo válida, inválida o vencida, reembolsos parciales consecutivos hasta el total, admin ve todo y el dueño solo lo suyo (IDOR), idempotencia ante doble click o doble submit | Races payment-method (PR #24-27): repetir el test 20 veces |
| **M7** | Ratings, tips y disputas | P2 | M, W(pro/admin) | rating anónimo no expone identidad en **ninguna** respuesta; doble rating → P2002 manejado (409); tip PERCENTAGE/FREE; disputa abre, transiciona y cierra | |
| **M8** | Tracking en vivo + bitácora | P2 | M(pro emite) → M/W(cliente y mapa admin) | WS con JWT inválido → desconexión; subscribe/unsubscribe; latencia de posición < 2 s; `tracking` REST sin guard (**probar el acceso anónimo**); bitácora con foto exige consentimiento | Maestro + mock de GPS del emulador (`adb emu geo fix`) |
| **M9** | Cumplimiento | P2 | M, W | consentimiento pendiente bloquea la operación (`@RequiresActiveConsent`); `USER_CONTENT_LIABILITY` **no exigido → hallazgo**; disclosure IA visible; eliminar cuenta → cancelar → confirmar → anonimización (job) | |
| **M10** | Admin backoffice | P2 | W | roles y permisos CRUD → efecto inmediato en `/auth/scope`; audit-log registra las acciones de M3, M6 y M10; analytics carga con DB poblada (seed:dummy); todas las tablas: paginación server-side, búsqueda, vacío, error y loading | Sin ordenamiento server-side (hallazgo de UX) |
| **M11** | Notificaciones | P3 | B, M | registro de token FCM; eventos `service_accepted/rejected/completed` encolados en Bull (verificar el job, no la entrega); un fallo de push **no** revierte el negocio y queda logueado; emails capturados en MailHog | |

B = Backend API (supertest), W = Web (Playwright), M = Mobile (Maestro).

**Matriz de error transversal** (aplica a cada módulo, en cada cliente): 400 de validación (mensaje de campo), 401
(redirige y conserva la intención), 403 (pantalla de sin acceso), 404, 409 (conflicto explicado), 429 (reintento con
backoff y aviso), 500 (estado de error con reintento, sin pantalla blanca), sin red (Mobile: banner offline) y backend
frío (Render: skeleton y timeout razonable).

---

## 4. Oleadas de ejecución

| Oleada | Contenido | Agentes en paralelo | DoD |
|---|---|---|---|
| **W0** | M0 completo + smoke (health, login admin por API, por Web y por Mobile) | 1 Sonnet (Backend), luego 1 Sonnet (Web) + 1 Sonnet (Mobile: Maestro, appId, `testID`) | `e2e:up && e2e:seed` idempotente; los 3 smoke en verde 3 corridas seguidas |
| **W1** | M1 + M2 en B, W y M | 3 Sonnet (uno por repo) | matriz de error de auth en verde; 403 renderizado |
| **W2** | M3 + M4 + harness cross-client | Sonnet (cross) + Haiku (flujos Maestro) | flujo "postulación → aprobación → servicio completado" cross-client verde |
| **W3** | M5 + M6 (+ k6 de pagos) | Sonnet Backend + Sonnet Web + Haiku Mobile | idempotencia y race 20/20; IDOR negativo |
| **W4** | M7 + M8 + M9 | Haiku (flujos) + Sonnet (WS y GPS) | anonimato verificado en todas las respuestas; WS sin JWT rechazado |
| **W5** | M10 + M11 + a11y y capturas completas | Haiku | axe sin violaciones *serious/critical*; set de capturas completo |
| **W6** | Auditoría de performance + UI/UX (§5, §6) → backlog priorizado | Opus analiza, Haiku documenta | backlog en `openspec/changes/` de cada repo |
| **W7** | CI: e2e-real nightly (compose en GitHub Actions) en Backend y Web; Maestro manual. **Aprobado por José el 2026-12-10, al final.** Detalle en §8c | Sonnet | job nightly verde, artefactos subidos, switch on/off probado |

### §8c W7 — e2e nightly configurable (decisión de José, 2026-12-10)
- Workflow `.github/workflows/e2e-nightly.yml` en Backend y Web: `schedule` (cron `0 6 * * *` = 03:00 PY) + `workflow_dispatch` (manual).
- **Switch on/off sin tocar código**: la variable de repo `E2E_NIGHTLY_ENABLED` (Settings → Secrets and variables → Actions → Variables) se evalúa en el job: `if: github.event_name == 'workflow_dispatch' || vars.E2E_NIGHTLY_ENABLED == 'true'`. Por defecto `true` mientras el repo sea público. Si el repo pasa a privado (plan Free: 2.000 min/mes, y la corrida diaria consume ~1.500), ponerla en `false`; el disparo manual sigue disponible. Alternativa equivalente: `gh workflow disable e2e-nightly.yml`.
- Stack: el mismo `docker-compose.e2e.yml`, seed y `e2e:serve`; provider de pago fake. **Nunca** Supabase ni Dinelco real; sin secretos reales.
- Web: hace checkout del backend (repo público, rama develop) y lo levanta antes de Playwright.
- Artefactos: reporte Playwright, capturas, logs §3.7 por servicio, informe QA. Falla → workflow rojo y aviso de GitHub.
- Documentar el switch en `test/qa/README.md` de cada repo.

Regla de corte: no se abre una oleada nueva con fallos P0/P1 abiertos de la anterior. Los fallos de producto
encontrados se registran como hallazgos (§7) y **no** se arreglan dentro del agente de test, salvo que sean triviales y del mismo repo.

---

## 5. Auditoría de ingeniería, arquitectura y performance

| Eje | Qué medir | Umbral objetivo | Herramienta |
|---|---|---|---|
| Latencia API | p50/p95 de los 20 endpoints más usados con DB poblada (seed:dummy ×10) | p95 < 300 ms en lectura, < 600 ms en escritura | k6 (10 VUs, 2 min) |
| N+1 / índices | listados admin (users, professionals, services, payments, audit-log), `locations/nearby` | sin seq scan sobre > 10k filas; queries por request ≤ 5 | Prisma query log + `EXPLAIN ANALYZE` |
| Paginación | todo `findMany` expuesto en un listado | 100 % paginado, `pageSize` máximo acotado | grep + test |
| Contrato de error | forma única `{statusCode, code, message, details}` en los 35 dominios | 100 % | supertest parametrizado |
| Seguridad | IDOR (recursos de otro usuario), endpoints sin guard, rate-limit por login, headers (helmet/CSP en Web), secretos en el binario Mobile | 0 IDOR, 0 sin guard no intencional | supertest + revisión |
| Web | LCP, INP, CLS, JS por ruta (admin vs. cliente), mapas cargados en diferido, client components innecesarios | LCP < 2,5 s, INP < 200 ms, CLS < 0,1; JS inicial < 200 kB gz en rutas de cliente | Lighthouse CI, bundle-analyzer |
| Mobile | arranque en frío, jank (frames > 16 ms) en listas y mapa, tamaño de APK, imágenes con caché | arranque < 2,5 s en gama media; < 1 % de frames con jank | DevTools profile, `flutter build apk --analyze-size` |
| Resiliencia | push o email caídos → el negocio sigue; Redis caído → ¿se cae el rate-limit? (fail-open o fail-closed explícito); reintentos idempotentes en pagos | comportamiento documentado y probado | chaos simple: `docker stop redis` |
| Arquitectura | drift de contrato: `types.generated.ts` de Web vs. Swagger actual; repositorios Dart vs. Swagger | 0 drift | `pnpm generate:api-types` + diff; script de paths en Dart vs. OpenAPI |

---

## 6. Auditoría UI/UX

### 6.1 Referencias (qué tomar de cada una)

| Referencia | Aplicar en | Patrón concreto |
|---|---|---|
| **Linear** | Web admin | densidad, atajos de teclado, filtros como "chips", estados vacíos con CTA |
| **Stripe Dashboard** | Web pagos, promos, tablas | DataTable con orden, filtros y columnas configurables; detalle en panel lateral (Sheet); montos y estados con badges sobrios |
| **Vercel / shadcn blocks** | Web general | jerarquía tipográfica, skeletons por bloque, toasts con acción "Deshacer" |
| **Airbnb** | Mobile cliente: búsqueda, perfil del profesional | cards con foto grande, rating visible, bottom sheets, CTA fijo abajo |
| **Uber / Rappi** | Mobile tracking y estado del servicio | mapa a pantalla completa + bottom sheet de estado, timeline de pasos, ETA |
| **Thumbtack / TaskRabbit** | presupuestos y comparación | comparación lado a lado, precio destacado, "recomendado" |
| **Revolut / Mercado Pago** | Mobile pagos | método por defecto visible, confirmación con resumen, recibo compartible |
| **Material 3 + Apple HIG** | Mobile base | touch targets ≥ 48 dp, contraste AA, Dynamic Type, haptics en acciones clave |

### 6.2 Hallazgos ya detectados (exploración, a confirmar con capturas)

| # | Repo | Hallazgo | Severidad | Propuesta |
|---|---|---|---|---|
| U1 | Mobile | Sin skeleton/shimmer (0 usos); loading con spinner genérico | warn | `TekoSkeleton` en el design system + variante por card o lista, integrada en `AsyncStateView` |
| U2 | Mobile | Sin componente de empty state; SnackBar nativo en 13 archivos | warn | `TekoEmptyState` (ilustración, título y CTA) y `TekoToast` (éxito/error/info con acción) |
| U3 | Mobile | Accesibilidad baja (~15 usos de Semantics en ~287 archivos) | **critical** (también bloquea Maestro) | `Semantics` y `tooltip` en botones de ícono; labels en inputs; reutilizarlos como selectores de Maestro |
| U4 | Web | Sin `DataTable` compartido: 25 tablas con lógica propia de vacío y paginación | warn | `DataTable` genérico (TanStack) con orden server-side, filtros chip, selección, columnas visibles, skeleton y empty state |
| U5 | Web | Sin `EmptyState` compartido | style | componente en `ui/` con story |
| U6 | Web | Dark mode parcial (solo 10 archivos con `dark:`) | warn | auditar con capturas en oscuro; migrar los colores hardcodeados a tokens |
| U7 | Web | `promotion-form-dialog.tsx` (437) y `professionals-table.tsx` (422) | style | dividir en secciones y subcomponentes; la promo, como formulario por pasos o en Sheet |
| U8 | Ambos | Contratos y bitácora con UI de staff mínima | warn | contrato: visor PDF + timeline de firmas; bitácora: timeline con fotos (estilo Uber) |
| U9 | Web | Filtros de consent-audit son inputs de id plano | warn | combobox con búsqueda (usuario/país) |

### 6.3 Checklist por pantalla (lo completa Haiku con las capturas y lo valida Opus)

Jerarquía visual (1 CTA primario) · espaciado en la escala de tokens · tipografía (máx. 3 tamaños por vista) · estados
loading/vacío/error/éxito · feedback < 100 ms al tocar · formularios (validación inline, teclado correcto, autofill) ·
targets ≥ 44/48 · contraste AA · claro y oscuro · responsive (360, 768, 1280, 1920) · textos i18n sin cortes · consistencia
con tokens (sin hex sueltos) · microinteracciones (transiciones de 150–250 ms).

Puntaje por pantalla de 1 a 5 en cada ítem → heatmap de pantallas peor puntuadas → backlog de rediseño ordenado por
(tráfico × puntaje bajo).

---

## 7. Registro de hallazgos y reportes

- Cada agente escribe `e2e-reports/<oleada>/<repo>.md` con: casos (✅/❌), evidencia (ruta del artefacto),
  hallazgos `F-<módulo>-<n>` con severidad, repro y archivo sospechoso.
- Opus valida cada ❌ y cada "cerrado" contra el código y los artefactos, y consolida en `e2e-reports/BACKLOG.md`.
- Los hallazgos de producto pasan a `openspec/changes/` del repo dueño, siguiendo la convención existente.

---

## 8. Plantilla de prompt para agentes ejecutores

> Actualizada el 2026-12-11 a la forma en que se trabajaron W1–W3. Checklist de arranque y notas
> por oleada: [`roadmap.md`](roadmap.md), sección "Cómo retomar cada oleada".

```
Repo: <ruta> · Rama: test/e2e-w<N>-<tema> (misma en los 3 repos, desde develop actualizado) · Modelo: <sonnet|haiku>
Contexto ya verificado (no re-explorar): <3-5 líneas de current-state.md y de §3 relevantes>
Objetivo: <casos del módulo M#> en <herramienta>, contra el stack e2e local (`pnpm e2e:up` + `pnpm e2e:seed`).
Trampas: <de la tabla §3 y de las notas de la oleada en roadmap.md>
Defectos: cada falla real se registra como DEF-<REPO>-<n> con su test (it.failing / test.fail) y se corrige
  en commits fix(<scope>) separados, con test de regresión. Decisiones de negocio o dinero: parar y preguntar.
NO tocar: otros repos, Supabase ni Dinelco real, .env reales, ramas develop/qa/master.
QA: documento en test/qa/ según openspec/ecosystem/qa-doc-standard.md (casos CP-*, informe por corrida,
  comentario de trazabilidad en cada test nuevo o tocado).
DoD: <criterio de la oleada>; 3 corridas verdes seguidas; 0 errores en lint, types y tests.
Commits: Conventional Commits en español, sin Co-Authored-By. Sin push ni PR: los abre Opus tras validar.
Al terminar: matar solo los PIDs propios y dejar el stack abajo si se pide (`pnpm e2e:down`).
```

---

## 8a. W3b — Pantallas faltantes en Web cliente y profesional (decisión de José, 2026-11-20)

Detectadas por el e2e real de W3: hoy solo se cubren por el BFF, Mobile sí las tiene. Se construyen en Web con el design system existente (DataTable, EmptyState, tokens, AA) y cada una con su e2e real.
**Depende de** la capa de pasarela del backend (`POST /payments/:id/checkout-session`, `GET /payments/:id/status`, provider fake para e2e).

| # | Rol | Pantalla | Backend | Referencia UX |
|---|---|---|---|---|
| 1 | Pro | Builder de presupuesto multi-opción (con catálogo de materiales) | budgets + material-catalog | Thumbtack (opciones con precio destacado) |
| 2 | Cliente | Comparador de opciones y elección | budgets `select` | Thumbtack / Airbnb (lado a lado, "recomendado") |
| 3 | Cliente y pro | Ver contrato, firmar en orden y descargar PDF | contracts | DocuSign (pasos de firma claros) |
| 4 | Cliente | **Pagar con el checkout Dinelco embebido** (iframe + postMessage + polling de estado "procesando") | checkout-session y status | Mercado Pago / Stripe Checkout |
| 5 | Cliente | Métodos de pago (alta, default, baja, no borrar el último) | payments/methods | Revolut |
| 6 | Cliente | Cupón en el pago (validar, aplicar y mostrar el descuento) | promotions validate/apply | Rappi / Uber |
| 7 | Cliente y staff | Disputas (abrir, seguimiento, retirar; staff resuelve) | payment-disputes | Stripe Disputes |
| 8 | Cliente | Propina post-servicio (PERCENTAGE/FREE) y recibo | tips | Uber |

DoD: e2e real multi-rol por pantalla, axe sin violaciones serious/critical, estados de loading, vacío y error, PYG con formato y logs limpios.

## 8b. Punto sano (2026-10-12)

| Repo | Rama | Estado |
|---|---|---|
| Backend | `test/e2e-w0-entorno` + `fix/hallazgos-exploracion-e2e` → unificando en `feat/e2e-entorno-y-blindaje-locations` | W0 hecho (smoke real 6/6 re-verificado); tracking eliminado; `/locations` blindado; rol COMPLIANCE |
| Web | `feat/admin-ui-datatable-emptystate` | 8 commits validados |
| Mobile | `feat/a11y-skeleton-emptystate-toast` | 4 commits validados; en curso: `exactLocationUpdated` |

Todo commiteado en local, sin push. Próximo paso: 1 PR por repo contra develop, enlazados y mergeados juntos. Después, W1.

## 9. Decisiones de José (2026-10-12)

1. Maestro para Mobile: **aprobado**.
2. Nightly en CI: **no**. Todo E2E real corre **solo local**; W7 queda reducida a scripts locales.
3. Flag de rate-limit por env (ignorado en production): **aprobado**.
4. Prioridad UI: **Web admin primero**.
5. Corregir los hallazgos de la exploración que valgan la pena: **sí**. En curso:
   - Backend: tracking sin guards (crítico), rol `compliance` en el seed, `USER_CONTENT_LIABILITY` según la spec 0011.
   - Web: U4–U7, U9.
   - Mobile: U1–U3.
   - Excluido: TaxConfig/IVA (decisión de negocio).
6. `USER_CONTENT_LIABILITY_DISCLAIMER`: **aplicado 2026-12-21** (decisión de José): exigido por defecto, desactivable con `CONSENT_USER_CONTENT_LIABILITY_REQUIRED=false`.
   `TrackingModule`: queda endurecido en `fix/hallazgos-exploracion-e2e` y sin registrar (código muerto; el flujo real es `/locations` + WS).
7. **Decidido**: eliminar `tracking`; TODO `/locations` con JWT; `nearby`/`area` con coordenada aproximada (~200–300 m)
   y solo profesionales en línea; coordenada exacta y `subscribeToProfessional` solo para el propio profesional, admin o
   cliente con servicio ACCEPTED/IN_PROGRESS. **Hecho** en `fix/hallazgos-exploracion-e2e` (a25c22a, validado). Contrato nuevo de WS:
   `locationUpdated` global = aproximada; `exactLocationUpdated` en la sala `professional:<id>` (requiere `subscribeToProfessional` autorizado).
   **Bloquea el merge del backend**: Mobile `assigned_professional_location_provider.dart` debe suscribirse y escuchar `exactLocationUpdated`;
   Web `features/locations/api.ts` y `locations-map.tsx` leen `currentLatitude`, pero el backend devuelve `latitude` (bug previo: los pines del mapa admin no salen).
   Pendientes de José: borrar `geo-tracking-db` (ya sin uso). Mongo solo queda para el health, así que se podría quitar del stack.
   Hallazgo original: `GET /locations/professional/:id`, `nearby`, `area`, `distance` y `online-count`
   son públicos, sin JWT. `subscribeToProfessional` deja a cualquier socket autenticado seguir en vivo a CUALQUIER profesional, sin vínculo de servicio.
