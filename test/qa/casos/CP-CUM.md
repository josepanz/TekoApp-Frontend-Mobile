# CP-CUM — Cumplimiento y bitácora (M8 bitácora, M9, oleada W4)

Repo: Mobile (MOB). Trazabilidad: plan maestro M8 (bitácora con foto exige consentimiento) y M9; DEF-MOB-004.
`USER_CONTENT_LIABILITY` no se exige hoy en el backend: hallazgo conocido, su corrección espera la decisión del equipo legal; Mobile no lo cubre ni lo "arregla".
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
| CP-MOB-CUM-021 | Aceptar documento: 409 explicado | widget | P1 | mensaje del backend | `legal_consent_screen_test.dart` · aceptar con error 409 explicado... |
| CP-MOB-CUM-022 | Aceptar documento: 400 con detalle por campo | widget | P1 | detalle visible | `legal_consent_screen_test.dart` · aceptar con error 400... |
| CP-MOB-CUM-023 | No se pueden cargar los pendientes: reintentar | widget | P1 | botón Reintentar | `legal_consent_screen_test.dart` · si no se pueden cargar los pendientes... |
| CP-MOB-CUM-030 | Pedir servicio con "asistido por IA" declara el disclosure aun si este falla | unitaria | P1 | PUT /ai-disclosures con la entidad y la nota; el pedido no falla | `test/features/services/providers/request_service_controller_provider_test.dart` · con aiAssisted... |
| CP-MOB-CUM-031 | Sin asistencia de IA no se llama a /ai-disclosures | unitaria | P2 | `verifyNever` | `request_service_controller_provider_test.dart` · sin aiAssisted... |
| CP-MOB-CUM-040 | Flujo: revocar consentimiento desde Privacidad y datos | e2e Maestro | P2 | grant revocado | `.maestro/m9-consentimiento-revocar.yaml` (escrito, sin ejecutar) |
| CP-MOB-CUM-041 | Flujo: aceptar documento legal pendiente vía 403 CONSENT_REQUIRED | e2e Maestro | P2 | acepta y la subida se reintenta sola | `.maestro/m9-consentimiento-aceptar.yaml` (escrito, sin ejecutar; depende del selector de archivos del emulador) |
| CP-MOB-CUM-042 | Flujo: solicitar eliminación de cuenta, ver aviso y cancelar | e2e Maestro | P2 | banner con "Cancelar eliminación" y luego desaparece | `.maestro/m9-eliminar-cuenta.yaml` (escrito, sin ejecutar) |

Cobertura previa que se mantiene: `account_deletion_screen_test.dart` (checkbox, éxito, DELETION_BLOCKED, ALREADY_REQUESTED), `account_deletion_banner_test.dart`, `consent_required_interceptor_test.dart` (403 CONSENT_REQUIRED con reintento), `privacy_and_data_screen_test.dart` (retención legal) y `ai_disclosure_badge_test.dart`.
