# CP-DSP — Disputas de un pago (M7, DEF-MOB-006)

Repo: Mobile (MOB). Paridad con `PaymentDisputesSection` del portal web, sobre los endpoints reales
`GET/POST /payments/:id/disputes` y `POST /payments/:id/disputes/:referenceId/withdraw`.
Cliente **y** profesional del pago pueden abrir y ver; solo quien la abrió puede retirarla mientras
siga OPEN. La cola y adjudicación (`/admin/disputes`) son de staff y no existen en la app.
Automatizados con Dio mockeado (es; uno en en). El flujo Maestro está escrito y NO se ejecutó.

| ID | Título | Tipo | Prio | Resultado esperado | Automatizado en |
|---|---|---|---|---|---|
| CP-MOB-DSP-001 | Parsea el historial `{ data: [...] }` | unitaria | P1 | estado, resolución, reembolso y partes | `test/features/payment_disputes/data/payment_disputes_repository_test.dart` · parsea el historial |
| CP-MOB-DSP-002 | Pago sin disputas = lista vacía | unitaria | P1 | `[]`, no error | `payment_disputes_repository_test.dart` · un pago sin disputas |
| CP-MOB-DSP-003 | 403 no es parte del pago | unitaria | P1 | `DisputeValidationFailure` con el mensaje | `payment_disputes_repository_test.dart` · 403 |
| CP-MOB-DSP-004 | Sin red | unitaria | P1 | `DisputeServiceUnavailableFailure` | `payment_disputes_repository_test.dart` · sin red |
| CP-MOB-DSP-005 | Abrir manda reason y description | unitaria | P1 | body `{reason, description}` | `payment_disputes_repository_test.dart` · manda reason y description |
| CP-MOB-DSP-006 | 409 ya hay una disputa activa | unitaria | P1 | `DisputeConflictFailure` con el mensaje | `payment_disputes_repository_test.dart` · 409 (ya hay...) |
| CP-MOB-DSP-007 | 400 pago no disputable | unitaria | P1 | `DisputeValidationFailure` | `payment_disputes_repository_test.dart` · 400 |
| CP-MOB-DSP-008 | Retirar / 409 el staff ya la tomó | unitaria | P1 | disputa WITHDRAWN / `DisputeConflictFailure` | `payment_disputes_repository_test.dart` · withdraw |
| CP-MOB-DSP-010 | Vacío en pago cobrado ofrece abrir | widget | P1 | texto vacío + botón abrir | `test/features/payment_disputes/widgets/payment_disputes_section_test.dart` · muestra el estado vacío... |
| CP-MOB-DSP-011 | Pago no cobrado no se puede disputar | widget | P1 | explicación y sin botón | `payment_disputes_section_test.dart` · un pago no cobrado... |
| CP-MOB-DSP-012 | Estado de carga | widget | P2 | spinner | `payment_disputes_section_test.dart` · muestra el estado de carga... |
| CP-MOB-DSP-013 | Error de carga con reintento | widget | P1 | mensaje y "Reintentar" recarga | `payment_disputes_section_test.dart` · si falla la carga... |
| CP-MOB-DSP-014 | Disputa propia OPEN: retirar, sin abrir otra | widget | P1 | botón retirar; sin botón abrir | `payment_disputes_section_test.dart` · lista la disputa propia... |
| CP-MOB-DSP-015 | La contraparte no puede retirar | widget | P1 | sin botón retirar | `payment_disputes_section_test.dart` · la contraparte... |
| CP-MOB-DSP-016 | En revisión: revisor y sin retirar | widget | P1 | "En revisión por Luis Gómez" | `payment_disputes_section_test.dart` · en revisión... |
| CP-MOB-DSP-017 | Resuelta: resolución, reembolso, notas; permite abrir otra | widget | P1 | textos y botón abrir | `payment_disputes_section_test.dart` · una disputa resuelta... |
| CP-MOB-DSP-018 | Descripción corta se valida en el cliente | widget | P1 | error de 10 caracteres, sin POST | `payment_disputes_section_test.dart` · abrir con descripción corta... |
| CP-MOB-DSP-019 | Abrir manda motivo y descripción | widget | P1 | body del POST y toast de éxito | `payment_disputes_section_test.dart` · abrir una disputa... |
| CP-MOB-DSP-020 | 409 al abrir: mensaje del backend y recarga | widget | P1 | toast con el mensaje; historial vuelve a pedirse | `payment_disputes_section_test.dart` · 409 al abrir... |
| CP-MOB-DSP-021 | Retirar con confirmación | widget | P1 | POST withdraw y toast | `payment_disputes_section_test.dart` · retirar pide confirmación... |
| CP-MOB-DSP-022 | Cancelar la confirmación no retira | widget | P2 | sin POST | `payment_disputes_section_test.dart` · cancelar la confirmación... |
| CP-MOB-DSP-023 | 409 al retirar sin mensaje | widget | P2 | error genérico | `payment_disputes_section_test.dart` · 409 al retirar... |
| CP-MOB-DSP-024 | i18n en inglés | widget | P2 | textos en en | `payment_disputes_section_test.dart` · los textos salen en inglés... |
| CP-MOB-DSP-030 | El detalle del pago incluye la sección | widget | P1 | título y botón abrir | `test/features/payments/widgets/payment_detail_screen_test.dart` · el detalle del pago muestra la sección de disputas |
| CP-MOB-DSP-040 | Flujo: abrir y retirar una disputa | e2e Maestro | P2 | "Disputa abierta." / "Disputa retirada." | `.maestro/m7-abrir-disputa.yaml` (escrito, sin ejecutar) |
