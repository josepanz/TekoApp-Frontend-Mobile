# TEKO — Flujo de ramas, versiones y promociones (gitflow)

> Aplica igual a los tres repos: `TekoApp-Backend`, `TekoApp-Frontend-Web` y
> `TekoApp-Frontend-Mobile`. Verificado contra la configuración real (`.releaserc.json`,
> workflows de `.github/` y manifiestos de `ci/`) el 2026-12-11.

## 1. Ramas permanentes

| Rama | Ambiente | Versión que genera | Ejemplo |
|---|---|---|---|
| `develop` | desarrollo | prerelease | `1.0.0-develop.22` |
| `qa` | QA | prerelease | `1.0.0-qa.7` |
| `master` | producción (rama por defecto de GitHub) | estable | `2.0.0` |

Cada push a una de estas ramas corre el pipeline (lint → test → build → docker → deploy) y
`semantic-release`, que calcula la versión, actualiza `CHANGELOG.md` y la versión del proyecto, y
commitea `chore(release): <versión> [skip ci]`.

**Nunca se commitea directo** a `develop`, `qa` ni `master`: todo entra por PR.

```mermaid
flowchart LR
  F[feat/fix/docs/...] -- PR squash --> D[develop]
  D -- PR merge commit --> Q[qa]
  Q -- PR merge commit --> M[master]
  H[fix/ urgente] -- PR --> Q
  H -- PR --> M
  Q -. back-merge .-> D
  M -. back-merge .-> D
```

## 2. Ramas de trabajo

- Se crean desde `develop` actualizado.
- Prefijo según el tipo de cambio: `feat/`, `fix/`, `refactor/`, `perf/`, `docs/`, `test/`,
  `chore/`, `ci/`. Nombre corto en kebab-case: `fix/payments-retry-after-failed`.
- Si un cambio toca más de un repo (una oleada, un contrato nuevo), la rama tiene **el mismo
  nombre en los tres** y cada PR enlaza a los otros.
- Commits en Conventional Commits y en español; `commitlint` los valida en el hook de commit.

## 3. Merge a `develop`: squash, y el título define la versión

Los PRs hacia `develop` se mergean con **squash**: queda un solo commit en `develop` y su título
es el que lee `semantic-release`. Por eso el título del PR tiene que ser un Conventional Commit.

| Título del squash | Versión |
|---|---|
| `feat!:` … o cuerpo con `BREAKING CHANGE:` | **major** |
| `feat:` o `refactor:` | **minor** |
| `fix:`, `perf:`, `docs:` o `ci:` | **patch** |
| `test:`, `chore:`, `style:`, `build:` | sin versión |

Ejemplo: una oleada de pruebas que además corrige defectos se titula `feat: …` o `fix: …`; si se
titulara `test: …`, no generaría versión aunque incluya correcciones.

## 4. Cambios que cruzan repos

1. Mismo nombre de rama en los repos afectados y PRs enlazados entre sí.
2. Se mergea **primero el backend**, con su CI en verde.
3. Después Web y Mobile, cada uno con su CI en verde.
4. Si el cambio es incompatible (se quita o renombra un campo, cambia un tipo o un `errorCode`),
   no se mergea el backend hasta que los clientes estén listos para mergear inmediatamente después.

## 5. Promoción `develop` → `qa` → `master`

1. PR de `develop` a `qa` (o de `qa` a `master`) con la plantilla de release
   (`.github/PULL_REQUEST_TEMPLATE/release.md` en el backend): commits incluidos, breaking changes,
   validaciones previas y plan de rollback.
2. **Merge commit, nunca squash.** El squash corta la ascendencia entre ramas: la promoción
   siguiente ve los mismos archivos como agregados por separado y aparecen decenas de conflictos
   que no son reales (pasó en el PR #46 del backend, con 47 conflictos estructurales).
3. Si la promoción tiene conflictos, se resuelven en una rama intermedia
   `promote/<destino>-AAAA-MM` (por ejemplo `promote/qa-2026-12`) creada desde la rama origen, en
   la que se mergea la rama destino; el PR va de esa rama a la destino.
4. Los tres repos se promueven **coordinados**, en el orden backend → Web → Mobile. Un ambiente
   con solo una parte promovida puede quedar inconsistente (por ejemplo, el corte a `/v1`).
5. Verificar después del merge que `semantic-release` publicó la versión en la rama destino.

## 6. Correcciones urgentes en `qa` o `master`

1. Rama `fix/…` creada desde la rama del ambiente afectado (`qa` o `master`).
2. PR hacia esa rama, con título `fix:` para que genere versión.
3. **Back-merge obligatorio**: PR de la rama del ambiente hacia `develop` (y hacia `qa` si el fix
   fue en `master`), con merge commit, para que la corrección no se pierda ni vuelva a aparecer
   como conflicto en la próxima promoción.

## 7. Reglas

- Los commits `chore(release): … [skip ci]`, el `CHANGELOG.md` y el número de versión los escribe
  `semantic-release`; no se editan a mano.
- Ningún merge sin CI en verde ni sin el ok explícito del dueño del proyecto (José Panza).
- Sin trailers `Co-Authored-By` de herramientas de IA en los commits.
- Las ramas de trabajo se borran después del merge.

## 8. Estado y pendientes (2026-12-11)

- **Back-merges pendientes en el backend:** cinco correcciones mergeadas directo en `qa` y `master`
  (PRs #48, #49, #50, #51 y el ajuste de dependencias de la promoción a `qa`) no están en
  `develop`. Hay que traerlas antes de la próxima promoción.
- **Ramas sin protección:** `develop`, `qa` y `master` no tienen protección en GitHub; hoy la regla
  de "solo por PR, con CI en verde" depende de la disciplina. Activar la protección (PR obligatorio,
  checks requeridos, sin force-push) es una decisión pendiente del dueño.
- **Ramas viejas:** quedan ramas de trabajo ya mergeadas sin borrar en los tres repos.
