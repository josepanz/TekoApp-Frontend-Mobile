# CP-RAT — Ratings, propinas y disputas (M7, oleada W4)

Repo: Mobile (MOB). Trazabilidad: plan maestro M7; DEF-MOB-002, DEF-MOB-003, DEF-MOB-006, DEF-MOB-007.
Automatizados con Dio mockeado, locale es. Los flujos Maestro están escritos y NO se ejecutaron (sin emulador ni dispositivo).

| ID | Título | Tipo | Prio | Resultado esperado | Automatizado en |
|---|---|---|---|---|---|
| CP-MOB-RAT-001 | 400 de validación en POST /ratings muestra el detalle por campo | unitaria | P1 | `backendMessage == 'comment must be a string'`, no el genérico | `test/features/ratings/data/ratings_error_matrix_test.dart` · 400 de validación expone el detalle por campo |
| CP-MOB-RAT-002 | 409 por doble calificación conserva el mensaje explicado | unitaria | P1 | mensaje del backend intacto | `ratings_error_matrix_test.dart` · 409 (doble calificación)... |
| CP-MOB-RAT-003 | 401/403/404 se clasifican con el mensaje del backend | unitaria | P1 | `RatingValidationFailure` con el mensaje | `ratings_error_matrix_test.dart` · 401/403/404 |
| CP-MOB-RAT-004 | Sin red y 5xx = servicio no disponible | unitaria | P1 | `RatingServiceUnavailableFailure` | `ratings_error_matrix_test.dart` · sin red y 5xx |
| CP-MOB-RAT-010 | Propina FREE manda mode FREE y amount, sin percentage | widget | P1 | body del POST `/payments/:id/tip` y toast de éxito | `test/features/payments/widgets/tip_dialog_test.dart` · propina FREE... |
| CP-MOB-RAT-011 | Sin elegir porcentaje ni monto no se puede enviar | widget | P2 | botón deshabilitado | `tip_dialog_test.dart` · sin elegir porcentaje ni monto... |
| CP-MOB-RAT-012 | 409 de propina muestra el mensaje explicado | widget | P1 | texto del backend | `tip_dialog_test.dart` · 409 muestra el mensaje explicado |
| CP-MOB-RAT-013 | 400 de propina muestra el detalle por campo | widget | P1 | `amount must be a positive number`, no "Múltiples errores" | `tip_dialog_test.dart` · 400 muestra el detalle por campo |
| CP-MOB-RAT-014 | Sin red al enviar la propina | widget | P1 | mensaje genérico de propina | `tip_dialog_test.dart` · sin red al enviar... |
| CP-MOB-RAT-015/016 | La config de propinas falla (sin red, 403, 404): se avisa y no se abre el diálogo | widget | P1 | toast, sin excepción sin manejar | `tip_dialog_test.dart` · si la config de propinas falla (...) |
| CP-MOB-RAT-020 | Flujo: calificar 5 estrellas + propina PERCENTAGE 10 % | e2e Maestro | P2 | "Calificación enviada" y "¡Gracias! Propina enviada" | `.maestro/m7-calificar-propina.yaml` (escrito, sin ejecutar) |
| CP-MOB-RAT-021 | Flujo: propina FREE | e2e Maestro | P2 | "¡Gracias! Propina enviada" | `.maestro/m7-propina-libre.yaml` (escrito, sin ejecutar) |
| CP-MOB-RAT-030 | Flujo: abrir disputa de pago | e2e Maestro | P2 | Ver CP-MOB-DSP-040 en `CP-DSP.md` (DEF-MOB-006 resuelto) | `.maestro/m7-abrir-disputa.yaml` (escrito, sin ejecutar) |

Cobertura previa que se mantiene: `payment_detail_screen_test.dart` (propina PERCENTAGE con chip, propina ya dejada, reembolso) y `ratings_repository_test.dart` / `rate` en `service_detail_screen_test.dart`.

Propinas según la configuración del servidor (DEF-MOB-007): ver CP-MOB-RAT-017..019 abajo.

| ID | Título | Tipo | Prio | Resultado esperado | Automatizado en |
|---|---|---|---|---|---|
| CP-MOB-RAT-017 | Con `isEnabled=false` no se ofrece la propina | widget | P1 | no existe el botón de propina | `tip_dialog_test.dart` · con propinas deshabilitadas no ofrece el botón de propina |
| CP-MOB-RAT-018 | Con `isMandatory=true` el diálogo no se puede omitir | widget | P1 | aviso de obligatoria, sin "Cancelar", tocar afuera/atrás no cierra, confirmar deshabilitado hasta elegir | `tip_dialog_test.dart` · con propina obligatoria avisa y el diálogo no se puede omitir |
| CP-MOB-RAT-019 | Con propina opcional el diálogo se puede cancelar | widget | P2 | existe "Cancelar" y cierra | `tip_dialog_test.dart` · con propina opcional el diálogo se puede cancelar |
