# TEKO — Documentación del ecosistema

Contexto compartido por los tres repos de TEKO: qué se quiere lograr, qué existe hoy, cómo se prueba y qué falta.
Esta carpeta es **idéntica en los tres repos** (`openspec/ecosystem/` de `TekoApp-Backend`, `TekoApp-Frontend-Web`
y `TekoApp-Frontend-Mobile`).

| Documento | Para qué leerlo |
|---|---|
| [`teko-ecosystem-ejecutivo.pdf`](teko-ecosystem-ejecutivo.pdf) | **Resumen ejecutivo** para compartir (socios, instituciones, inversores): idea, modelo, estado y plan, sin detalle técnico. Se genera desde `executive-summary.md` |
| [`teko-ecosystem-completo.pdf`](teko-ecosystem-completo.pdf) | **Documento completo** y detallado: visión, estado actual, hoja de ruta, plan E2E, gitflow, estándar QA y Dinelco, con índice. Se genera desde los `.md` de esta carpeta |
| [`executive-summary.md`](executive-summary.md) | Fuente editable del PDF ejecutivo |
| [`vision.md`](vision.md) | Hacia dónde va TEKO: Marketplace, Enterprise, Academy y Fundación; estructura jurídica, fondo social, modelo de datos futuro y roadmap. También sirve como prompt de sistema del agente CTO |
| [`current-state.md`](current-state.md) | Qué existe hoy: repos, pagos, calidad, defectos corregidos, decisiones y pendientes |
| [`e2e-master-plan.md`](e2e-master-plan.md) | Plan maestro de pruebas e2e reales (módulos M0–M11, oleadas W0–W7) |
| [`qa-doc-standard.md`](qa-doc-standard.md) | Cómo se documenta cada corrida de pruebas en `test/qa/` |
| [`dinelco-checkout-spec.md`](dinelco-checkout-spec.md) | Integración con Dinelco Checkout embebido |
| [`gitflow.md`](gitflow.md) | Ramas, versiones, promociones develop → qa → master y hotfixes |
| [`roadmap.md`](roadmap.md) | Pendientes con checklist: oleadas E2E, blindaje de seguridad y calidad (OWASP, Sonar), SIFEN y decisiones |
| [`img/`](img/) | Diagrama de capas e infografías conceptuales (sus cifras son ilustrativas; ver la nota en `vision.md`) |

## Relación con el resto del repo
- `../project.md`, `../decisions.md`, `../specs/` y `../changes/`: detalle técnico de **este** repo. Lo de esta
  carpeta es transversal y no lo reemplaza.
- `test/qa/` (en la raíz del repo): casos de prueba e informes de cada corrida, según `qa-doc-standard.md`.

## Cómo se mantiene
- Se edita en cualquiera de los tres repos y se sincroniza a los otros dos en el mismo PR conjunto, para que no
  diverjan (los tres repos se clonan uno al lado del otro).
- `tools/sync.mjs` regenera los dos PDFs, actualiza `MANIFEST.sha256` y copia la carpeta a los repos hermanos. Uso:
  `cd openspec/ecosystem/tools && npm install && node sync.mjs` (`--pdf-only` para regenerar solo los PDFs).
- `MANIFEST.sha256` permite verificar que las tres copias son iguales: `sha256sum -c MANIFEST.sha256`.
- Los nombres de archivo van en minúsculas y kebab-case, sin espacios ni tildes.
