# TEKO — Hoja de ruta técnica y pendientes

> Lista viva de lo que falta hacer en los tres repos, con el plan de blindaje de seguridad y
> calidad. Actualizada al **2026-12-11**. Complementa a [`current-state.md`](current-state.md)
> (estado actual) y a [`e2e-master-plan.md`](e2e-master-plan.md) (oleadas de pruebas).
>
> Se marca `[x]` al cerrar cada punto, en el mismo PR que lo cierra.

**Orden sugerido: las oleadas W no se frenan**

Las oleadas E2E (W1–W4) encontraron y cerraron más de 80 defectos reales, así que siguen como el
eje del trabajo. La Fase S corre **en paralelo**, sin frenarlas, y cada oleada aporta a ella:

1. **W4** junto con **S0**: cerradas el 2026-12-20. **S1** (herramientas en CI) sigue pendiente
   de las decisiones de herramientas.
2. **W5** junto con **S4**: crear las tareas de seguridad y registrar el `AuditInterceptor`
   (S2-A09).
3. **W6** junto con **S2 y S3**, en oleadas de corrección como W1–W3. La auditoría de performance
   y UI/UX de W6 alimenta S3.
4. **W7** junto con **S5**: nightly e2e y escaneos programados.
5. Promoción a `master` y Dinelco real, cuando no queden hallazgos críticos ni altos.

Cada oleada W suma sus casos de seguridad: IDOR negativo, auth de WebSockets, límites y rate
limit en los módulos que toca. Ninguna oleada arranca sin la orden de José.

**Roles:** Opus audita y valida contra el código, Sonnet implementa y Haiku documenta.

---

## Estado de partida (2026-12-11)

- **Backend:** el job "Security Scan" corre `pnpm audit --audit-level=high` y Trivy sobre la
  imagen, pero Trivy tiene `exit-code: 0` y **nunca hace fallar el pipeline**.
- **Web y Mobile:** no tienen ningún escaneo de seguridad.
- **Ningún repo** tiene Dependabot ni SonarQube.
- **GitHub:** el escaneo de secretos con bloqueo en el push está activo.

### Cerrado el 2026-12-20

- [x] W4 mergeada en los tres repos (BE #62, Web #46, Mobile #93).
- [x] Bloqueo temporal de login con espera creciente y aviso por correo, en lugar del bloqueo
  permanente de la cuenta.
- [x] Las reseñas públicas solo muestran el nombre del autor.
- [x] Al anonimizar una cuenta se borran sus contraseñas guardadas.
- [x] Headers de seguridad en Web con CSP en modo Report-Only.

### Cerrado el 2026-12-11

- [x] W3 mergeada en los tres repos (BE #55, Web #39, Mobile #86).
- [x] Documentación del ecosistema, licencia propietaria y archivos de comunidad.
- [x] CONTRIBUTING detallado, código de conducta y [`gitflow.md`](gitflow.md).
- [x] Back-merge de `qa` y `master` a `develop`: las promociones ya salen sin conflictos.
- [x] Rulesets: `develop` solo por PR con CI; `qa` y `master` solo con merge commit; el dueño
  queda exento.
- [x] Variable `E2E_NIGHTLY_ENABLED=false` en Backend y Web (interruptor de W7).

---

## Fase S — Blindaje de seguridad y calidad

Recomendada antes de promover a `master` y antes de activar Dinelco real.

### S0. Preparación

- [x] Modelo de amenazas STRIDE por flujo crítico: auth, pagos y pasarela, uploads y documentos
  de identidad, ubicación en vivo, admin y backoffice. Se guarda fuera de los repos (son públicos)
  mientras tenga brechas abiertas.
- [ ] Inventario de superficie de ataque:
  - [ ] endpoints públicos (Basic Auth y sin auth), WebSockets, webhooks y callbacks de la pasarela;
  - [ ] rutas del BFF de Web;
  - [ ] deep links de Mobile.
- [ ] Clasificar los datos sensibles (identidad, ubicación exacta, antecedentes, pagos) y dónde vive
  cada uno: Postgres, Mongo, S3/MinIO, logs.
- [ ] Estándar objetivo:
  - [ ] **OWASP ASVS 4.0 nivel 2** para Backend y Web.
  - [ ] **OWASP MASVS L1 + R** para Mobile.
  - [ ] **OWASP API Security Top 10 (2023)** y **OWASP Top 10 (2021)** como lista de control.

### S1. Herramientas automáticas en CI

- [ ] **SonarQube**: elegir entre SonarCloud (gratis con repos públicos, pago en privados) y
  SonarQube Community self-hosted en docker (gratis). Decisión de José.
  - [ ] Perfil de reglas: "Sonar way" más reglas de seguridad (hotspots), complejidad cognitiva
    ≤ 15, duplicación ≤ 3 % y cobertura del código nuevo ≥ 80 %.
  - [ ] Quality gate obligatorio en el PR (se suma a los checks requeridos de los rulesets).
  - [ ] Importar la cobertura: lcov de jest y vitest, y la de `flutter test` para Mobile.
- [ ] **SAST** adicional: CodeQL (gratis en públicos) o Semgrep con reglas `p/owasp-top-ten`,
  `p/nodejs`, `p/typescript`, `p/react` y `p/secrets`.
- [ ] **Dependencias**:
  - [ ] Dependabot para npm, pub, github-actions y docker, en los tres repos.
  - [ ] Activar `dependabot_security_updates`.
  - [ ] `pnpm audit` y `osv-scanner` también en Web y Mobile.
- [ ] **Imágenes**:
  - [ ] Trivy con `exit-code: 1` en HIGH y CRITICAL.
  - [ ] Agregar Trivy a Web.
  - [ ] Generar SBOM (CycloneDX) en cada release.
- [ ] **Secretos**:
  - [ ] gitleaks sobre toda la historia de los tres repos.
  - [ ] Revisar `dart_defines.local.json` en Mobile y el secret de Basic Auth embebido en la app.
- [ ] **DAST**: OWASP ZAP baseline y API scan, con el OpenAPI del backend, contra el stack e2e
  local. Nunca contra Supabase.
- [ ] **Mobile**: MobSF sobre el APK y el AAB (permisos, almacenamiento, red, ofuscación).
- [ ] **Infra**:
  - [ ] Checkov o kube-linter sobre `ci/*/1_deployment.yml` (límites, probes, `securityContext`,
    `runAsNonRoot`).
  - [ ] Hadolint sobre los Dockerfile.

### S2. Revisión manual guiada por OWASP Top 10 (2021) y API Top 10 (2023)

Opus audita contra el código; un hallazgo por tarea.

- [ ] **A01 / API1 / API5 — Control de acceso e IDOR**
  - [ ] Matriz endpoint × rol × dueño: cada endpoint con `referenceId` probado con otro usuario,
    otro rol y sin token. Se espera 403 o 404, nunca datos ajenos.
  - [ ] Test e2e de IDOR negativo por dominio: servicios, pagos, presupuestos, contratos, disputas,
    archivos, documentos, ratings y propinas.
  - [ ] Ningún endpoint resuelve por `id` interno ni acepta un `userId` o `professionalId` del
    cliente sin validar dueño.
  - [ ] Los WebSockets validan el JWT y la pertenencia a la sala.
- [ ] **API3 — Exposición de propiedades:** los DTOs de respuesta no filtran campos internos
  (`id`, hashes, tokens, datos de otros), y los de request no permiten mass assignment
  (`whitelist` y `forbidNonWhitelisted`).
- [ ] **A02 — Criptografía**
  - [ ] RS256: rotación de claves, `exp` corto en el access token y refresh token rotativo con
    revocación.
  - [ ] Cookies `httpOnly`, `Secure` y `SameSite`.
  - [ ] TLS en todos los ambientes.
  - [ ] Cifrado en reposo de documentos de identidad.
- [ ] **A03 — Inyección**
  - [ ] Todo `$queryRaw` y `$executeRaw` va con parámetros, nunca con `Unsafe` concatenado.
  - [ ] Revisar filtros de Mongo con input del usuario.
  - [ ] Revisar nombres de archivo en S3.
  - [ ] En Web, ningún `dangerouslySetInnerHTML` sin sanitizar.
- [ ] **A04 / API6 — Diseño inseguro y flujos de negocio**
  - [x] Montos siempre calculados por el servidor (DEF-BE-058).
  - [ ] Idempotencia en pagos y reembolsos.
  - [ ] Límites de cupones y propinas.
  - [ ] Transiciones de estado condicionales.
  - [ ] Antifraude básico: velocidad de intentos de pago y de creación de cuentas.
- [ ] **A05 — Configuración**
  - [ ] Helmet y headers de seguridad en Backend y Web: CSP, HSTS, X-Frame-Options,
    Referrer-Policy y Permissions-Policy.
  - [ ] CORS estricto por ambiente.
  - [ ] Swagger deshabilitado o protegido en producción.
  - [ ] Errores sin stack trace.
  - [ ] `frame-ancestors` acotado para el iframe de la pasarela.
- [ ] **A06 — Componentes vulnerables:** cubierto por S1, más una política de actualización de
  dependencias.
- [ ] **A07 / API2 — Autenticación**
  - [ ] Rate limit en login, registro, recuperación y verificación.
  - [ ] Bloqueo progresivo.
  - [ ] Política de contraseñas.
  - [x] Logout que invalida el token.
  - [ ] Sin enumeración de usuarios en registro y recuperación.
  - [ ] Evaluar 2FA para admin.
- [ ] **A08 — Integridad**
  - [ ] Firma o verificación del callback de la pasarela.
  - [x] Validación de `event.origin` en el `postMessage` del checkout.
  - [ ] Actions de GitHub fijadas por SHA.
  - [ ] Lockfiles congelados.
- [ ] **A09 — Logs y monitoreo**
  - [ ] Registrar el `AuditInterceptor` (pendiente de W5).
  - [ ] Logs sin datos personales, tokens ni contraseñas.
  - [ ] Alertas de 401/403 masivos y de errores 5xx (Sentry ya integrado).
- [ ] **A10 / API7 — SSRF:** ninguna URL que mande el usuario se usa para hacer fetch desde el
  servidor (presigned URLs, avatares, webhooks).
- [ ] **API4 — Consumo de recursos**
  - [ ] Paginación con `pageSize` máximo.
  - [ ] Límite de tamaño de body y archivos (5 MB, alineado con el ingress).
  - [ ] Timeouts.
  - [ ] Rate limit global y por usuario.
- [ ] **API8 / API9 — Inventario y versiones:** endpoints viejos fuera de `/v1`, módulos muertos
  y endpoints de debug.
- [ ] **API10 — APIs de terceros:** validar respuestas de Dinelco, FCM, S3 y Twilio, con timeouts y
  sin confiar ciegamente en sus datos.
- [ ] **Mobile (MASVS)**
  - [ ] Tokens en `flutter_secure_storage` y nada sensible en SharedPreferences.
  - [ ] Evaluar certificate pinning.
  - [ ] Ofuscación del release (`--obfuscate --split-debug-info`).
  - [ ] Deep links validados.
  - [ ] Detección de root/jailbreak, si corresponde al riesgo.
  - [ ] Sacar el secret de Basic Auth del binario.

### S3. Calidad de diseño: SOLID, KISS, DRY y YAGNI

Opus audita, Sonnet refactoriza con tests.

- [ ] Reglas de arquitectura automáticas con `dependency-cruiser` en Backend y Web:
  - [ ] `api/*` nunca importa Prisma.
  - [ ] `common/` no depende de dominios.
  - [ ] Sin ciclos entre módulos.
  - [ ] En Web, nada de `fetch` en `app/`.
- [ ] Sonar como medidor: complejidad cognitiva, duplicación y code smells.
- [ ] Tareas por archivo grande o service con muchas responsabilidades. Candidatos en
  [`e2e-master-plan.md`](e2e-master-plan.md) §6: `promotion-form-dialog.tsx`,
  `professionals-table.tsx`, `payments.service.ts`.
- [ ] **YAGNI:** eliminar dependencias sin uso (Stripe nunca se integró), módulos muertos, flags
  sin uso y código comentado. Herramientas: `knip`, `depcheck`.
- [ ] **DRY:** helpers compartidos de verificación de dueño y de transición de estado, para no
  repetirlos por dominio.

### S4. Correr, clasificar y crear tareas

Haiku documenta; Opus valida cada hallazgo contra el código.

- [ ] Primera corrida completa de S1 en los tres repos, con su informe en `test/qa/informes/`
  según [`qa-doc-standard.md`](qa-doc-standard.md).
- [ ] Clasificar cada hallazgo:
  - [ ] Severidad: crítica, alta, media o baja (CVSS en dependencias).
  - [ ] Tipo: código, dependencia, diseño, infra o configuración.
  - [ ] Falsos positivos descartados con justificación escrita.
- [ ] Un issue de GitHub por hallazgo real:
  - [ ] Labels `security`, `severity:*`, `type:*` y `owasp:A0x`.
  - [ ] Plazo objetivo: crítica 48 h, alta 7 días, media 30 días, baja en backlog.
- [ ] Correcciones en oleadas como W1–W3: un PR por repo, enlazados, con su test de regresión (un
  IDOR corregido trae su test negativo).

### S5. Cierre y mantenimiento

- [ ] Volver a escanear hasta quedar sin críticas ni altas abiertas.
- [ ] Quality gate de Sonar en verde.
- [ ] Obligatorios en CI: Trivy con fallo, auditoría de dependencias, SAST y quality gate, sumados
  a los rulesets.
- [ ] Escaneo programado semanal: Dependabot, ZAP baseline y Trivy de las imágenes publicadas.
- [ ] `security.md` en esta carpeta: estándar adoptado, herramientas, cómo correr cada escaneo y
  política de plazos.
- [ ] Evaluar un pentest externo antes de abrir pagos reales.

---

## Plan de pruebas E2E

- [x] **W4** (mergeada 2026-12-20): M7 (ratings, propinas y disputas), M8 (tracking en vivo y bitácora) y M9
  (cumplimiento: consentimientos, disclosure de IA y eliminación de cuenta), más los tests de
  autenticación de WebSockets de S2-A01.
- [ ] **W5**: módulos restantes, accesibilidad, capturas y `AuditInterceptor` (S2-A09).
- [ ] **W6**: auditoría de performance y UI/UX, que alimenta S3.
- [ ] **W7**: e2e nightly en GitHub Actions (interruptor ya creado); se le puede sumar el ZAP
  semanal de S5.
- [ ] Flujos Maestro de Mobile en un emulador.
- [ ] Cobertura del backend: funciones ≥ 80 % (hoy 75 %) y ramas ≥ 70 % (hoy 67 %).

## Cómo retomar cada oleada sin perder contexto

Todo lo necesario para arrancar una oleada en frío, sin depender de una conversación anterior.

**Fuentes de verdad**

| Qué | Dónde |
|---|---|
| Alcance de cada oleada y módulo (M0–M11, W0–W7) | [`e2e-master-plan.md`](e2e-master-plan.md) §3 y §4 |
| Plantilla de prompt para el agente ejecutor (actualizada 2026-12-11) | [`e2e-master-plan.md`](e2e-master-plan.md) §8 |
| Estado real, defectos ya corregidos y decisiones | [`current-state.md`](current-state.md) |
| Cómo documentar cada corrida | [`qa-doc-standard.md`](qa-doc-standard.md) y `test/qa/` de cada repo |
| Ramas, PRs y versiones | [`gitflow.md`](gitflow.md) |
| Reglas técnicas de cada repo | `.github/CONTRIBUTING.md` y `.agents/rules/` |

**Checklist de arranque (cada oleada)**

1. Orden explícita de José para esa oleada.
2. Los tres repos en `develop` actualizado y limpios. Rama de la oleada con el mismo nombre en los
   tres, por ejemplo `test/e2e-w4-ratings-tracking-cumplimiento`.
3. Docker Desktop encendido y stack e2e del backend: `pnpm e2e:up`, `pnpm e2e:seed` y, para el e2e
   de Web, `pnpm e2e:serve` (backend en `:3100`, Web en `:3001`).
   - Si `e2e:up` falla por el puerto 58025, es la reserva de Hyper-V de Windows: publicar la UI de
     MailHog en otro puerto (en W3 se usó 58300) hasta que se corrija el compose.
4. Nunca contra Supabase ni contra Dinelco real: la pasarela es la fake.
5. Un agente por repo con la plantilla de §8 del plan, que incluye el estándar QA y la prohibición
   de trailers `Co-Authored-By`.
6. Cierre:
   - 3 corridas consecutivas en verde e informes en `test/qa/informes/`;
   - Opus valida contra el código, no contra el reporte del agente;
   - PRs enlazados, backend primero, squash con título `feat:` o `fix:`;
   - merge con el ok de José.
7. Al cerrar, actualizar `current-state.md` (oleadas, números, defectos) y marcar este roadmap.

**Notas para W4**

- M8: el módulo `tracking` (REST sin guards) ya se eliminó; `locations` cubre su función, con
  ubicación aproximada global y la exacta solo para quien tiene el servicio asignado. Probar el
  acceso anónimo y con otro usuario a `locations` y al WebSocket.
- M8 en Mobile requiere emulador y mock de GPS (`adb emu geo fix`); sin dispositivo, los flujos
  Maestro quedan escritos pero sin correr, como en W1–W3.
- M9: `USER_CONTENT_LIABILITY` se exige desde 2026-12-21 (decisión de José): `403 CONSENT_REQUIRED` al
  crear servicios y calificaciones, salvo `CONSENT_USER_CONTENT_LIABILITY_REQUIRED=false` o que staff
  no haya publicado ninguna versión activa.
- Pendiente de Mobile que pasa a W5: aplicar el cupón con el mismo precio que calcula
  el servidor (oferta aceptada o precio fijo), no con `finalAmount ?? totalAmount`.
- Sumar desde la Fase S: IDOR negativo en ratings, propinas y disputas, y auth del WebSocket.

## Promoción y repos

- [ ] Promover `develop` → `qa` → `master` con merge commit, en orden backend → Web → Mobile
  (ver [`gitflow.md`](gitflow.md)). Ideal: después de cerrar críticas y altas de S4.
- [ ] Revisar el deploy del backend: usa secrets de ArgoCD y `KUBECONFIG_B` que no están cargados.
- [ ] Borrar las ramas ya mergeadas.
- [ ] Cambiar el puerto 58025 de MailHog en `docker-compose.e2e.yml`: Windows lo reserva para
  Hyper-V.
- [ ] Actualizar `.agents/rules/test.md` del backend: menciona una carpeta `test/mocks/` que no
  existe.

## Tokens y repos privados (los configura José)

- [ ] Confirmar que `GH_TOKEN` tiene permisos `repo` y `workflow` y no está por vencer.
- [ ] Si los paquetes de ghcr pasan a privados: PAT con `read:packages` y regenerar el secret
  `regcred` del cluster.
- [ ] Si los repos pasan a privados: evaluar GitHub Pro (sin Pro los rulesets no se aplican) y el
  costo de SonarCloud y CodeQL, o ir a SonarQube self-hosted y Semgrep.

## Producto y técnica

- [ ] **Dinelco real:** API key propia, dominio autorizado para el iframe y callback público.
  Requiere antes S2-A08 (verificación del callback).
- [ ] **Mobile:** cupón con el precio del servidor, migración de `material.dart` a `material_ui`
  (hoy el CI está fijado en Flutter 3.44.8) y secret de Basic Auth fuera del binario.
- [ ] **Web**, mejoras de UI que quedaron a medias:
  - [ ] UI-WEB-005: autocompletado de dirección con geocoding pago (decisión de José).
  - [ ] UI-WEB-007: accesos de modo y admin en la home.
  - [ ] UI-WEB-008: nombres en el detalle del pago (falta el endpoint en el backend).
  - [ ] UI-WEB-010: serie histórica para el gráfico del dashboard.

## Facturación electrónica (SIFEN / e-Kuatia)

Obligatoria para facturar en Paraguay. Hoy `TaxConfig` tiene el IVA en 0 y no hay integración.

**Referencias**

- Librería de referencia:
  [roshkadev/rshk-jsifenlib](https://github.com/roshkadev/rshk-jsifenlib). Es open source
  y está en Java: integración con SIFEN de la SET (DNIT).
- [*Guía de Pruebas para el Sistema e-Kuatia*](https://www.dnit.gov.py/documents/20123/424160/Guia+de+Pruebas+para+e-kuatia.pdf/715a15bf-d866-afe3-49e2-c10e05242c95?t=1770659877488),
  DNIT, febrero de 2026.
- [Documentación técnica](https://www.dnit.gov.py/web/e-kuatia/documentacion-tecnica): Manual
  Técnico versión 150, notas técnicas, recomendaciones del servicio asincrónico, estructura y XSD
  del DE.
- [Guías](https://www.dnit.gov.py/web/e-kuatia/guias), entre ellas *Habilitación como Facturador
  Electrónico*. Soporte: [Contáctenos](https://www.dnit.gov.py/web/e-kuatia/contactenos).

**Resumen de la guía de pruebas**

- Hay dos ambientes. En el de pruebas los documentos no tienen valor jurídico; en el de producción
  los DTE aprobados sí tienen valor tributario.
- Datos que hay que usar en pruebas:
  - timbrado, establecimiento y punto de expedición reales, generados en Marangatu al habilitarse;
  - datos reales del emisor y del receptor, tal como figuran en Marangatu;
  - razón social del emisor y primer ítem con la leyenda "DOCUMENTO ELECTRÓNICO SIN VALOR
    COMERCIAL NI FISCAL - GENERADO EN AMBIENTE DE PRUEBA";
  - CSC genérico de prueba (IdCSC 0001 y 0002) publicado en la guía, para el hash del QR.
- Autenticación mutua (TLS) con un certificado cualificado de firma electrónica de un prestador
  habilitado por el MIC. El certificado debe llevar el RUC del emisor y el uso extendido
  `clientAuth`. También se prueba con un certificado no válido (puede ser autogenerado).
- Servicios web a probar: recepción sincrónica, recepción asincrónica por lotes, consulta de
  resultado de lote, consulta de DE, recepción de eventos y consulta de RUC.
- Pruebas mínimas por tipo de documento (FE, NCE, NDE, AFE y NRE; la FE con al menos 2 ítems):

  | Escenario | Mínimo |
  |---|---|
  | Sincrónico, datos correctos (aprobados) | 5 por tipo |
  | Sincrónico, datos incorrectos (rechazados, errores distintos) | 5 por tipo |
  | Asincrónico, correctos | 5 por tipo en 1 lote (sugiere lotes de 30 a 50) |
  | Asincrónico, incorrectos | 5 por tipo en 1 lote (sugiere lotes de 3 a 5) |
  | Eventos como emisor | 5 cancelaciones; inutilización: 2 de FE y 1 de NCE, NDE y AFE |
  | Eventos como receptor | 3 de cada uno: conformidad, disconformidad, desconocimiento, notificación de recepción y ajuste de evento |
  | Consulta de DTE | 3 por tipo |
  | KuDE (PDF) | 1 por tipo |
  | Consulta por QR | 2 por tipo |

- La guía no fija plazos ni el trámite de habilitación: eso está en la guía de habilitación.

**Qué implica para TekoApp**

- Hacen falta RUC real, timbrado electrónico y certificado cualificado **antes** de poder probar.
  No se puede adelantar en el ambiente de pruebas con datos ficticios.
- La guía pide los 5 tipos de documento, aunque TekoApp probablemente solo use factura y nota de
  crédito (reembolsos). Hay que confirmar si la habilitación exige los 5 o solo los que se emiten.
- El certificado es para autenticación TLS y para firmar el XML. Se guarda como secreto, nunca en
  el repo ni en la imagen.

**Pasos**

- [x] Guía de pruebas conseguida y resumida (arriba).
- [ ] Leer la guía de habilitación y el Manual Técnico vigente (v150) con sus notas técnicas y XSD.
- [ ] Leer la documentación y la librería y resumir el flujo: timbrado, firma digital, envío
  (sincrónico y por lotes), consulta, eventos de cancelación e inutilización, KuDE y CDC.
- [ ] Decidir la arquitectura. La librería es Java y el backend es NestJS, así que hay que elegir
  entre:
  - un microservicio Java que use la librería;
  - una implementación propia en Node tomando la librería como referencia (respetando su licencia);
  - un proveedor externo.

  Decisión de José, con criterio de costo y mantenimiento.
- [ ] Certificado digital y timbrado de la empresa (José con un contador).
- [ ] Definir con un contador `TaxConfig`: IVA 10 %, 5 % y exento, y a quién se le factura (al
  cliente, la comisión de la plataforma, etc.).
- [ ] Diseñar con seguridad desde el inicio: el certificado como secreto, nunca en el repo, y
  auditoría de cada documento emitido.
- [ ] Recorrer la guía de pruebas de la DNIT en su ambiente de pruebas y documentar cada caso en
  `test/qa/` según el estándar QA.

## Decisiones de José o de terceros

- [ ] **Legal:** (`USER_CONTENT_LIABILITY` ya se exige por defecto desde 2026-12-21; falta el texto legal real), más una política de privacidad y retención
  alineada con los datos sensibles de S0.
- [ ] **Producto:** permiso del rol compliance para listar usuarios.
- [ ] **Fiscal:** `TaxConfig` y SIFEN (sección anterior).
- [ ] **Infra:** separar los entornos de qa y producción, y publicar en las tiendas.
- [ ] **Costos de herramientas:** SonarCloud o SonarQube, CodeQL o Semgrep, pentest externo.
