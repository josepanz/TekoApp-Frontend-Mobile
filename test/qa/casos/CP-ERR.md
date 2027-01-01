# CP-ERR — Envelope de error del backend (transversal, oleada W4)

Repo: Mobile (MOB). Trazabilidad: DEF-MOB-002.

| ID | Título | Tipo | Prio | Resultado esperado | Automatizado en |
|---|---|---|---|---|---|
| CP-MOB-ERR-001 | `extractBackendMessage` prefiere el detalle por campo (`error.errors`) al `message` genérico de un 400 de validación, devuelve `message` si no hay `errors` y `null` si la respuesta no tiene la forma esperada | unitaria | P1 | "campo A; campo B" / mensaje / `null` | `test/core/api_client/backend_error_message_test.dart` (3 casos) |
