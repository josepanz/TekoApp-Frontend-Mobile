# TEKO — Estado actual del software

> Foto al **2026-12-11**. Complementa a [`vision.md`](vision.md), que trata hacia dónde va el ecosistema; este
> documento cubre qué existe hoy, cómo se valida y qué falta. Los datos salen del código de los repos y de los
> informes QA de cada uno (`test/qa/informes/`).

---

## 1. Resumen

- **El Marketplace funciona de punta a punta** en los tres clientes: backend NestJS, portal web Next.js y app
  Flutter. Una cuenta opera como cliente, profesional o admin.
- Desde el 2026-10-12 se valida con **pruebas e2e reales** (frontend contra el backend real, con base de datos y
  servicios propios del entorno de prueba). Antes solo había pruebas con mocks.
- Esas pruebas encontraron y permitieron corregir **más de 60 defectos**. Varios eran críticos de seguridad o de
  dinero (sección 5).
- **Pagos:** hasta noviembre de 2026 ningún flujo completaba un pago. Hoy existe una pasarela agnóstica con
  **Dinelco Checkout embebido**. Falta la conexión real con Dinelco (sección 3).
- **Calidad documentada:** cada corrida de pruebas deja un informe QA según
  [`qa-doc-standard.md`](qa-doc-standard.md).

## 2. Repositorios

| Repo | Stack | Versión en `develop` | Rol |
|---|---|---|---|
| `TekoApp-Backend` | NestJS 10, Prisma 6 + PostgreSQL (47 modelos), MongoDB (notificaciones), Redis (Bull + rate-limit), socket.io, FCM, storage S3 | 1.0.0-develop.21 | API única, 35 dominios en `src/api`, RBAC por permisos |
| `TekoApp-Frontend-Web` | Next.js 16 App Router, React 19, TanStack Query/Table, shadcn, Tailwind 4, next-intl | 1.0.0-develop.18 | Portal de cliente, profesional y backoffice admin; BFF `/api/backend/[...path]` |
| `TekoApp-Frontend-Mobile` | Flutter 3, Riverpod, go_router, dio, socket_io_client, FCM | 1.0.0-develop.12 | App única con modo cliente/profesional |

**Infraestructura (free tier):** Render (backend), Vercel (web), Supabase (Postgres + Storage), MongoDB Atlas y Redis
Cloud. dev, qa y prod comparten instancia por ahora. **Las pruebas nunca corren contra Supabase**: usan un stack local
propio (`docker-compose.e2e.yml`).

**Versionado:** semantic-release por repo. Cada oleada de pruebas se entrega en **un PR por repo, enlazados entre sí**
y mergeados juntos (backend primero), con squash y título `feat`/`fix` para que genere versión.

## 3. Pagos y pasarela

| Pieza | Estado |
|---|---|
| Capa agnóstica `PaymentGatewayProvider` (`src/modules/payment-gateway`) | **Hecha.** Expone crear sesión embebida, consultar sesión, reembolsar y declarar capacidades |
| Proveedor **Dinelco Checkout embebido** | **Hecho en código.** Iframe con form POST del `integrityToken`; el `postMessage` del iframe es solo para la UI; la confirmación real llega por callback verificado contra la API de Dinelco + conciliación cada 10 min |
| Proveedor **fake** | **Hecho.** Imita el iframe y los eventos de Dinelco; se usa en todas las pruebas e2e |
| Monto del cobro | **Lo calcula el servidor** (oferta aceptada → precio fijo → total, menos la promoción registrada). Un monto distinto enviado por el cliente → 409 `PAYMENT_AMOUNT_MISMATCH` |
| Comisión | Configurable en `PlatformCommissionConfig`; se corrigió un error que la multiplicaba ×100 (comisión de 500 %) |
| Reembolsos | **Agnósticos:** si el proveedor puede (Dinelco: solo reversa total, ≤ 24 h, una vez), va por la pasarela; si no, se registra un **reembolso manual auditado** (pendiente → completado por staff con nota). El negocio nunca queda limitado por el proveedor |
| Web | Pantalla de pago con el iframe, polling del estado, cupón, métodos de pago, disputas, cola de reembolsos manuales, propina y recibo |
| Mobile | Adaptado al contrato nuevo (sin monto, con `promotionCode`, errores 409 traducidos, reintento tras fallo) |
| **Conexión real con Dinelco** | **Bloqueada.** El token del portal de comercios da 401 en `dev-checkout.dinelco.com.py` y el host interno requiere la VPN de Bepsa. Hace falta: API key propia, autorizar el dominio web para el iframe (`frame-ancestors`) y un callback público (backend en Render) |

Detalle técnico: [`dinelco-checkout-spec.md`](dinelco-checkout-spec.md) y `TekoApp-Backend/openspec/changes/0014`.

## 4. Calidad y pruebas

### 4.1 Cómo se prueba
- **Backend:** jest + supertest contra la app real y el stack e2e local (Postgres, Mongo, Redis, MinIO y MailHog en
  puertos propios). `pnpm e2e:serve` levanta el backend en `:3100` para los clientes.
- **Web:** Playwright contra el backend real (`playwright.real.config.ts`, BFF de Next en `:3001`). Además, regresión
  visual (`toHaveScreenshot`, 390 y 1440 px, claro y oscuro) contra el fake-backend y accesibilidad con axe.
- **Mobile:** tests unitarios y de widget (`flutter test`) y 8 flujos **Maestro** listos, todavía sin ejecutar
  porque falta un emulador o dispositivo.
- **Concurrencia e IDOR:** las operaciones de dinero y de estado se prueban con 20 pedidos simultáneos y con
  intentos de acceder a recursos ajenos.
- **Logs:** cada corrida e2e guarda y resume los logs de cada servicio; un error 5xx o una excepción no manejada
  impide el veredicto APROBADO.

### 4.2 Oleadas
Plan completo: [`e2e-master-plan.md`](e2e-master-plan.md).

| Oleada | Alcance | Estado |
|---|---|---|
| W0 | Entorno e2e aislado y smoke | Mergeada (2026-10-12) |
| W1 | Autenticación y catálogos | Mergeada (2026-10-13) |
| W2 | Onboarding profesional y marketplace multi-rol | Mergeada (2026-11-20) |
| **W3** | Presupuesto, contrato, pagos, promociones, pasarela + 8 pantallas web + rediseño UI | **Mergeada 2026-12-11** (BE #55, Web #39, Mobile #86) |
| **W4** | Calificaciones, propinas y disputas, seguimiento en vivo, cumplimiento | **Mergeada 2026-12-20** (BE #62, Web #46, Mobile #93) |
| W5 | Admin y auditoría, notificaciones, accesibilidad y capturas completas | Pendiente |
| W6 | Auditoría de performance y UI/UX → backlog priorizado | Pendiente |
| W7 | e2e real nightly en GitHub Actions, con interruptor `E2E_NIGHTLY_ENABLED` | Pendiente, aprobado para el final |

### 4.3 Números de W4

| Repo | Unitarias | e2e real | Otros |
|---|---|---|---|
| Backend | 1936/1936 | 453/453 × 3 corridas | Lint, format y build sin observaciones |
| Web | 553/553 | 139/139 × 3 corridas | Visual 273/273 sin diferencias; axe sin violaciones graves |
| Mobile | 709/709 | — (Maestro sin dispositivo) | `flutter analyze` sin observaciones |

### 4.4 Números de W3

| Repo | Unitarias | e2e real | Otros |
|---|---|---|---|
| Backend | 1838/1838 | 344/344 × 3 corridas | Cobertura: líneas 81,6 %, funciones 75,0 %, ramas 67,4 % |
| Web | 535/535 | 112/112 × 3 corridas | Visual 273/273 × 3 sin diferencias; axe sin violaciones graves |
| Mobile | 663/663 | — (Maestro sin dispositivo) | `flutter analyze` sin observaciones |

## 5. Defectos importantes corregidos (2026-10 a 2026-12)

| Tipo | Defecto | Solución |
|---|---|---|
| Privacidad | La ubicación exacta del profesional se difundía a todos por WebSocket y `/locations` era público | Ubicación aproximada global; la exacta solo a quien tiene el servicio asignado; endpoints con JWT |
| Seguridad | Módulo `tracking` sin guards | Eliminado; `locations` cubre su función |
| Seguridad | Cualquier usuario autenticado editaba categorías y promociones | Permisos por rol |
| Seguridad | `presigned-url` firmaba cualquier archivo, incluidos documentos de identidad ajenos | Acceso por dueño verificado en la base |
| Seguridad | IDOR: ver, modificar y pagar servicios ajenos; borrar archivos ajenos | Verificación de dueño en cada endpoint |
| Dinero | Comisión de 500 % | Porcentaje dividido por 100 |
| Dinero | El cliente decidía el monto a pagar | El servidor calcula el monto |
| Dinero | Un pago se podía editar después de creado | Monto inmutable (corregir = reembolso + pago nuevo) |
| Dinero | Un pago fallido bloqueaba el reintento | Reintento permitido, seguro ante concurrencia |
| Robustez | Errores de validación devolvían 500 | Envelope de error uniforme con 400 |
| Producto | No se llegaba a Mi perfil ni al logout en mobile | Acceso desde la barra superior |
| Auth | El logout no invalidaba el token | Lista de tokens revocados en Redis |
| Auth | Cinco intentos fallidos bloqueaban la cuenta para siempre (y un tercero podía bloquear a cualquiera) | Bloqueo temporal con espera creciente y aviso por correo |
| Privacidad | Las reseñas públicas exponían email y teléfono del autor | Solo nombre y apellido |
| Privacidad | La anonimización dejaba las contraseñas guardadas | Se borran en la misma transacción |

## 6. Funcionalidades agregadas durante el plan
- Reactivación de profesionales suspendidos con motivo obligatorio e historial de estados auditado.
- Reglas de promoción por categoría, por servicio y de primera compra.
- 8 pantallas web de cliente y profesional que faltaban: armado y comparación de presupuestos, contrato con firma y
  PDF, pago embebido, métodos de pago, cupón, disputas y propina con recibo.
- Rediseño UI web (hallazgos UI-WEB-001..011): sidebar agrupado, tablas como tarjetas en móvil, home del cliente,
  ubicación con mapa, detalle de pago legible y dashboard con colas de revisión.

## 7. Decisiones tomadas por José

| Fecha | Decisión |
|---|---|
| 2026-10-12 | Pruebas solo locales; Maestro para mobile; prioridad UI = admin web |
| 2026-10-12 | El disclaimer `USER_CONTENT_LIABILITY` queda desarrollado pero sin exigir hasta que lo vea el equipo legal |
| 2026-10-12 | `TaxConfig` no se toca por ahora |
| 2026-12-21 | `USER_CONTENT_LIABILITY` se exige por defecto (servicios y calificaciones), desactivable por configuración; una cuenta sin verificar se borra de inmediato (borrado lógico); propina inválida mantiene 400; el admin NO puede borrar calificaciones |
| 2026-11-20 | Pasarela = Dinelco, en modo checkout embebido; mientras tanto, token del portal como integrador |
| 2026-11-20 | Un pago creado no cambia de monto; las reglas de promoción que la web ya enviaba se implementan |
| 2026-11-20 | Reembolsos agnósticos al proveedor, con reembolso manual auditado cuando el proveedor no puede |
| 2026-11-20 | Sumar a la web las 8 pantallas faltantes y la validación visual de pantallas |
| 2026-12-10 | W7 (e2e nightly) al final, con interruptor para apagarlo si los repos pasan a privados |
| 2026-12-10 | Licencia **propietaria** (todos los derechos reservados) a nombre de José Panza en los tres repos |

## 8. Pendientes y riesgos abiertos

| Tema | Detalle | Quién lo destraba |
|---|---|---|
| Dinelco real | API key propia, dominio autorizado para el iframe, callback público | José con el equipo de Dinelco |
| Auditoría | `AuditInterceptor` existe pero no está registrado: muchas acciones no guardan el actor | W5 |
| Cobertura backend | Funciones 75 % (umbral 80) y ramas 67 % (umbral 70) | Refuerzo de tests |
| Mobile | Ejecutar los flujos Maestro en un emulador liviano | Al final del plan |
| Mobile | Aplicar el cupón con el mismo precio que usa el servidor | W5 |
| Mobile | Secret de Basic Auth embebido en la app | Decisión técnica pendiente |
| Mobile | CI fijado en Flutter 3.44.8: desde 3.47 `material.dart` está deprecado (migrar a `material_ui`) | Decisión técnica pendiente |
| Web | UI-WEB-005/007/008/010 parciales: geocoding pago, endpoint de nombres en pagos, serie histórica para el dashboard | José (costo) y backend |
| Legal | ~~Exigir `USER_CONTENT_LIABILITY`~~ (cerrado 2026-12-21: exigido por defecto) — queda pendiente el texto legal real de la versión | Equipo legal |
| Producto | Permiso del rol compliance para listar usuarios | José |
| Fiscal | `TaxConfig` (IVA hoy en 0) y facturación electrónica SIFEN | José con un contador |
| Infra | Separar los entornos qa y prod; publicar en las tiendas | Fase 1 del roadmap |

## 9. Próximos pasos
El detalle con checklist está en [`roadmap.md`](roadmap.md).

1. Arrancar W5 (W4 mergeada el 2026-12-20) y, en paralelo, S1 de la Fase S (herramientas en CI).
2. W5 → W6 → W7 según [`e2e-master-plan.md`](e2e-master-plan.md), cada una con su par de la Fase S.
3. Emulador liviano y corrida de Maestro en mobile.
4. Promoción a `master` sin hallazgos críticos ni altos; después, conexión real con Dinelco.
5. Facturación electrónica SIFEN (referencias y pasos en `roadmap.md`).
6. Después, la Fase 2 de [`vision.md`](vision.md): estructura legal y primera división Enterprise.

## 10. Mapa de documentos

| Documento | Qué contiene | Se relaciona con |
|---|---|---|
| [`vision.md`](vision.md) | Visión del ecosistema (Marketplace, Enterprise, Academy, Fundación), estructura jurídica, financiamiento social, modelo de datos futuro, roadmap y rol del agente CTO | Este documento (estado real) |
| `current-state.md` (este) | Estado real del software, calidad, pagos, decisiones y pendientes | Todos |
| [`e2e-master-plan.md`](e2e-master-plan.md) | Plan maestro de pruebas e2e reales: módulos M0–M11, oleadas W0–W7, auditorías y plantilla de prompt | `qa-doc-standard.md`; `test/qa/` de cada repo |
| [`qa-doc-standard.md`](qa-doc-standard.md) | Estándar de documentación QA (ISO/IEC/IEEE 29119-3 simplificado) | `test/qa/` de cada repo |
| [`dinelco-checkout-spec.md`](dinelco-checkout-spec.md) | Especificación de la integración con Dinelco Checkout embebido | `TekoApp-Backend/openspec/changes/0014` |
| [`gitflow.md`](gitflow.md) | Ramas, versiones, promociones y hotfixes | `.github/CONTRIBUTING.md` de cada repo |
| [`roadmap.md`](roadmap.md) | Pendientes con checklist: oleadas E2E, Fase S de seguridad y calidad, SIFEN y decisiones | Este documento; `e2e-master-plan.md` |
| [`teko-ecosystem-ejecutivo.pdf`](teko-ecosystem-ejecutivo.pdf) | Resumen ejecutivo para compartir: idea, modelo, estado y plan | Se genera desde `executive-summary.md` |
| [`teko-ecosystem-completo.pdf`](teko-ecosystem-completo.pdf) | Documento completo y detallado, con todos los `.md` de esta carpeta | Se genera desde los `.md` |
| `img/` | Diagrama de capas e infografías conceptuales | `vision.md` |

Cada repo tiene además su propio `openspec/` (`project.md`, `decisions.md`, `specs/`, `changes/`) con el detalle
técnico de su parte y `test/qa/` con los casos de prueba y los informes de cada corrida.
