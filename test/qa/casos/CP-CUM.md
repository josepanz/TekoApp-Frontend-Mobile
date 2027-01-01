# CP-CUM — Cumplimiento y bitácora (M8 bitácora, M9, oleada W4)

Repo: Mobile (MOB). Trazabilidad: plan maestro M8 (bitácora con foto exige consentimiento) y M9; DEF-MOB-004.
`USER_CONTENT_LIABILITY_DISCLAIMER`: el backend (BE PR #64) lo exige en `POST /services`, `POST /ratings` y `POST /ratings/professional-to-client` (403 `CONSENT_REQUIRED`); Mobile lo pide antes del POST y reacciona al 403 (CP-MOB-CUM-050..060).
Automatizados con repositorios falsos o Dio mockeado. Los flujos Maestro están escritos y NO se ejecutaron.

| ID | Título | Tipo | Prio | Resultado esperado | Automatizado en |
|---|---|---|---|---|---|
| CP-MOB-CUM-001 | Bitácora: 400 con detalle por campo | widget | P1 | detalle visible, sheet abierto | `test/features/service_progress/widgets/add_progress_entry_sheet_test.dart` · error 400 con detalle por campo... |
| CP-MOB-CUM-002 | Bitácora: 403 con mensaje del backend | widget | P1 | mensaje visible | `add_progress_entry_sheet_test.dart` · error 403 con mensaje... |
| CP-MOB-CUM-003 | Bitácora: 404 | widget | P2 | mensaje genérico | `add_progress_entry_sheet_test.dart` · error 404... |
| CP-MOB-CUM-004 | Bitácora: sin red / 5xx | widget | P1 | mensaje genérico | `add_progress_entry_sheet_test.dart` · error sin red / 5xx... |
| CP-MOB-CUM-010 | Eliminar cuenta sin red: mensaje genérico, sin éxito falso | widget | P1 | error genérico, sin pantalla de éxito | `test/features/account_deletion/widgets/account_deletion_screen_test.dart` · error sin red... |
| CP-MOB-CUM-011 | Eliminar cuenta con 403/404/5xx | widget | P1 | igual a CUM-010 | `account_deletion_screen_test.dart` · error 403/404/5xx... |
| CP-MOB-CUM-020 | Aceptar documento: sin red / 5xx avisa al usuario | widget | P0 | toast `legalConsentAcceptError` (DEF-MOB-004) | `test/features/legal_consents/widgets/legal_consent_screen_test.dart` · aceptar con error sin red / 5xx... |
| CP-MOB-CUM-021 | Aceptar documento: 409 (ya aceptada) cuenta como éxito, sin toast de error | widget | P1 | la pantalla se cierra sin error (cambia el criterio anterior "409 explicado") | `legal_consent_screen_test.dart` · muestra el deslinde de contenido pendiente y trata el 409... |
| CP-MOB-CUM-022 | Aceptar documento: 400 con detalle por campo | widget | P1 | detalle visible | `legal_consent_screen_test.dart` · aceptar con error 400... |
| CP-MOB-CUM-023 | No se pueden cargar los pendientes: reintentar | widget | P1 | botón Reintentar | `legal_consent_screen_test.dart` · si no se pueden cargar los pendientes... |
| CP-MOB-CUM-030 | Pedir servicio con "asistido por IA" declara el disclosure aun si este falla | unitaria | P1 | PUT /ai-disclosures con la entidad y la nota; el pedido no falla | `test/features/services/providers/request_service_controller_provider_test.dart` · con aiAssisted... |
| CP-MOB-CUM-031 | Sin asistencia de IA no se llama a /ai-disclosures | unitaria | P2 | `verifyNever` | `request_service_controller_provider_test.dart` · sin aiAssisted... |
| CP-MOB-CUM-040 | Flujo: revocar consentimiento desde Privacidad y datos | e2e Maestro | P2 | grant revocado | `.maestro/m9-consentimiento-revocar.yaml` (escrito, sin ejecutar) |
| CP-MOB-CUM-041 | Flujo: aceptar documento legal pendiente vía 403 CONSENT_REQUIRED | e2e Maestro | P2 | acepta y la subida se reintenta sola | `.maestro/m9-consentimiento-aceptar.yaml` (escrito, sin ejecutar; depende del selector de archivos del emulador) |
| CP-MOB-CUM-042 | Flujo: solicitar eliminación de cuenta, ver aviso y cancelar | e2e Maestro | P2 | banner con "Cancelar eliminación" y luego desaparece | `.maestro/m9-eliminar-cuenta.yaml` (escrito, sin ejecutar) |
| CP-MOB-CUM-050 | Preflight sin pendientes, o con pendientes que no son el deslinde: no abre el flujo | unitaria | P1 | cero eventos al puente | `test/features/legal_consents/providers/user_content_consent_preflight_provider_test.dart` · sin pendientes... / con otros documentos... |
| CP-MOB-CUM-051 | Preflight con el deslinde pendiente abre el flujo y sigue si el usuario acepta | unitaria | P0 | 1 evento al puente, resuelve sin error | `user_content_consent_preflight_provider_test.dart` · con el deslinde pendiente abre el flujo... |
| CP-MOB-CUM-052 | Preflight con el deslinde pendiente lanza `ConsentDeclinedFailure` si lo rechaza | unitaria | P0 | excepción, el caller no hace el POST | `user_content_consent_preflight_provider_test.dart` · ...lanza ConsentDeclinedFailure... |
| CP-MOB-CUM-053 | Preflight: si falla `GET /legal/consents/pending` sigue (decide el backend con el 403) | unitaria | P1 | no abre el flujo, no lanza | `user_content_consent_preflight_provider_test.dart` · si falla la consulta... |
| CP-MOB-CUM-054 | Pedir servicio: deslinde rechazado no hace `POST /services` | unitaria | P0 | `state.error` = `ConsentDeclinedFailure`, `verifyNever` del POST | `request_service_controller_provider_test.dart` · si el usuario rechaza el deslinde... |
| CP-MOB-CUM-055 | Calificar (cliente→profesional y profesional→cliente): pasa por el preflight; rechazado no hace el POST | unitaria | P0 | preflight 1 vez; con rechazo, `verifyNever` de `/ratings` y `/ratings/professional-to-client` | `test/features/ratings/providers/rate_controller_provider_test.dart` |
| CP-MOB-CUM-056 | Pantalla de pedir servicio con deslinde pendiente sin aceptar: avisa y no crea | widget | P0 | texto "Necesitás aceptar el deslinde..." y sin POST | `test/features/services/widgets/request_service_screen_test.dart` · con el deslinde de contenido pendiente y sin aceptarlo... |
| CP-MOB-CUM-057 | La pantalla de consentimiento muestra el deslinde con su nombre y `contentUrl`; aceptar con 409 lo trata como éxito | widget | P1 | título "Deslinde de responsabilidad por contenido", enlace de lectura, cierre sin toast de error | `legal_consent_screen_test.dart` · muestra el deslinde de contenido pendiente... |
| CP-MOB-CUM-058 | `accept` trata el 409 (ya aceptada) como éxito; otros errores siguen siendo error | unitaria | P1 | sin error con 409; error con 5xx | `test/features/legal_consents/providers/legal_consents_controller_provider_test.dart` |
| CP-MOB-CUM-059 | El interceptor reintenta UNA sola vez tras un `403 CONSENT_REQUIRED` | unitaria | P1 | si el reintento vuelve a dar `CONSENT_REQUIRED` no se abre otro flujo y se propaga el error | `test/core/api_client/consent_required_interceptor_test.dart` · no vuelve a pedir consentimiento... |
| CP-MOB-CUM-060 | Flujo: calificar con el deslinde pendiente → aceptar → la calificación se envía | e2e Maestro | P2 | "Calificación enviada" tras aceptar | `.maestro/m9-deslinde-contenido.yaml` (escrito, sin ejecutar) |

Cobertura previa que se mantiene: `account_deletion_screen_test.dart` (checkbox, éxito, DELETION_BLOCKED, ALREADY_REQUESTED), `account_deletion_banner_test.dart`, `consent_required_interceptor_test.dart` (403 CONSENT_REQUIRED con reintento), `privacy_and_data_screen_test.dart` (retención legal) y `ai_disclosure_badge_test.dart`.
