# CP-PAY — Pagos: contrato W3 (monto del servidor, promoción, 409, reintento, details)

Repo: Mobile (MOB). Trazabilidad: DEF-BE-058, DEF-BE-055, DEF-BE-057 (backend rama `test/e2e-w3-presupuesto-contrato-pagos`, commit d234eb3).
Todos son automatizados (unitaria/widget, Dio mockeado). Los flujos Maestro de pago no existen aún: reproducir un pago FAILED real requiere un seed con pasarela fallida y dispositivo (pendiente de ejecución: sin dispositivo).

| ID | Título | Tipo | Prio | Resultado esperado | Automatizado en |
|---|---|---|---|---|---|
| CP-MOB-PAY-001 | POST /payments no manda `amount` ni `promotionCode` sin cupón | unitaria | P0 | el body no tiene esas claves | `test/features/payments/data/payments_repository_test.dart` · crea el pago mandando el professionalId como UUID |
| CP-MOB-PAY-002 | Manda `promotionCode` con cupón | unitaria | P0 | body con `promotionCode`, sin `amount` | `payments_repository_test.dart` · manda promotionCode cuando hay cupón aplicado |
| CP-MOB-PAY-003 | 409 PAYMENT_AMOUNT_MISMATCH expone `details.expectedAmount` | unitaria | P0 | `PaymentAmountMismatchFailure.expectedAmount == 85000.5` | `payments_repository_test.dart` · 409 PAYMENT_AMOUNT_MISMATCH expone details.expectedAmount |
| CP-MOB-PAY-004 | MISMATCH sin details | unitaria | P1 | `expectedAmount` nulo | `payments_repository_test.dart` · ...sin details... |
| CP-MOB-PAY-005 | 409 PAYMENT_PROMOTION_NOT_APPLICABLE tipado | unitaria | P0 | `PaymentPromotionNotApplicableFailure` | `payments_repository_test.dart` |
| CP-MOB-PAY-006 | 409 SERVICE_AMOUNT_UNKNOWN tipado | unitaria | P0 | `PaymentServiceAmountUnknownFailure` | `payments_repository_test.dart` |
| CP-MOB-PAY-007 | 409 PAYMENT_AMOUNT_NOT_PAYABLE tipado | unitaria | P0 | `PaymentAmountNotPayableFailure` | `payments_repository_test.dart` |
| CP-MOB-PAY-008 | 409 desconocido sigue siendo conflicto genérico | unitaria | P1 | `PaymentConflictFailure` | `payments_repository_test.dart` |
| CP-MOB-PAY-009 | details de método filtrados a la lista cerrada | unitaria | P0 | PAN/CVV/`detail` no viajan | `payments_repository_test.dart` · descarta claves fuera de la lista cerrada |
| CP-MOB-PAY-010 | Pantalla: con cupón manda promotionCode, no amount | widget | P0 | body del POST | `pay_service_screen_test.dart` · con cupón manda promotionCode y no manda amount |
| CP-MOB-PAY-011 | MISMATCH muestra el monto esperado | widget | P0 | "Ahora corresponde pagar Gs. 85000" | `pay_service_screen_test.dart` |
| CP-MOB-PAY-012..014 | PROMOTION_NOT_APPLICABLE / SERVICE_AMOUNT_UNKNOWN / AMOUNT_NOT_PAYABLE con mensaje i18n propio | widget | P0 | texto es, no el del backend | `pay_service_screen_test.dart` · 409 <code> muestra mensaje i18n |
| CP-MOB-PAY-015 | Reintento tras error sin reaplicar la promoción | widget | P0 | `/promotions/apply` 1 vez, `/payments` 2 veces | `pay_service_screen_test.dart` · reintenta tras un error... |
| CP-MOB-PAY-017 | Últimos 4 dígitos viajan como `cardLast4` | widget | P1 | `details == {cardLast4: 4242}` | `add_payment_method_screen_test.dart` |
| CP-MOB-PAY-018 | Un valor que no son 4 dígitos se rechaza en el form | widget | P1 | error y sin POST | `add_payment_method_screen_test.dart` |
| CP-MOB-PAY-019..020 | Pago FAILED/CANCELLED ofrece Reintentar y abre `/pagos/pagar/:serviceId` | widget | P0 | botón visible y navegación | `test/features/payments/widgets/payment_retry_test.dart` |
| CP-MOB-PAY-021 | Pago PENDING/COMPLETED no ofrece reintento | widget | P0 | sin botón | `payment_retry_test.dart` |
| CP-MOB-PAY-022 | La base del monto replica al servidor: finalAmount → oferta aceptada más reciente → fixedPrice → totalAmount (oferta aceptada sin precio cae a fixedPrice; pendientes no cuentan) | unitaria | P0 | 6 casos de orden de la base | `test/features/payments/models/payable_base_amount_test.dart` |
| CP-MOB-PAY-023 | Sin finalAmount, el monto y el `serviceAmount` de la validación del cupón salen de la oferta aceptada (W4) | widget | P0 | se ve 80000 y `/promotions/validate` recibe `serviceAmount == 80000` | `pay_service_screen_test.dart` · sin finalAmount calcula el monto y valida el cupón... |

## Historial propio y solicitudes de reembolso (2026-12-28)

| ID | Título | Tipo | Prio | Resultado esperado | Automatizado en |
|---|---|---|---|---|---|
| CP-MOB-PAY-024 | El historial usa `GET /payments/me` sin filtros | unitaria | P0 | una llamada, lista mapeada | `payments_repository_test.dart` · fetchMyPayments; `payment_history_screen_test.dart` |
| CP-MOB-PAY-025 | En modo profesional avisa y no pide pagos | widget | P0 | texto propio, sin request | `payment_history_screen_test.dart` |
| CP-MOB-PAY-026 | El detalle no ofrece reembolso directo | widget | P0 | sin botón "Reembolsar" | `payment_detail_screen_test.dart` |
| CP-MOB-PAY-030..034 | Listar (paginado), crear con y sin monto, 409/400 tipados, cancelar | unitaria | P0 | rutas y bodies del contrato | `refund_requests_repository_test.dart` |
| CP-MOB-PAY-035..041 | Solicitar, validar motivo y monto, 409, cancelar pendiente, ver rechazo con motivo, pago no reembolsable | widget | P0 | mensajes i18n y estado visible | `refund_request_section_test.dart` |

## Notificaciones de pagos (2026-12-29)

| ID | Título | Tipo | Prio | Resultado esperado | Automatizado en |
|---|---|---|---|---|---|
| CP-MOB-PAY-042 | Reembolso y decisión de solicitud abren el detalle del pago | unitaria | P1 | ruta `/pagos/historial/:referenceId` para `payment_refunded`, `refund_request_approved` y `refund_request_rejected` | `push_notification_payload_test.dart` · resuelve reembolsos y decisiones de solicitud al detalle del pago |
| CP-MOB-PAY-043 | Reembolso sin `referenceId` no navega | unitaria | P2 | ruta nula | `push_notification_payload_test.dart` · un reembolso sin referenceId no navega |
| CP-MOB-PAY-044 | El aviso de cobro no abre el detalle del cliente | unitaria | P1 | `payment_collected` sin ruta | `push_notification_payload_test.dart` · payment_collected no abre el detalle del pago del cliente |
| CP-MOB-PAY-045 | Un `referenceId` que no es UUID no navega | unitaria | P1 | ruta nula | `push_notification_payload_test.dart` · no interpola un referenceId que no sea un UUID |

## Captcha en pago y alta de solicitudes (2026-12-31)

| ID | Título | Tipo | Prio | Resultado esperado | Automatizado en |
|---|---|---|---|---|---|
| CP-MOB-PAY-CAP-001 | Cada acción con sesión usa su modo | unitaria | P0 | desafío solo para la acción activa | `captcha_session_actions_test.dart` |
| CP-MOB-PAY-CAP-002 | El alta de servicio viaja como `service_create` | unitaria | P0 | nombre de acción correcto | `captcha_session_actions_test.dart` |
| CP-MOB-PAY-CAP-003 | Backend sin `actionModes` | unitaria | P1 | no pide captcha en pago ni alta | `captcha_session_actions_test.dart` |
| CP-MOB-PAY-CAP-004 | Rechazo del captcha y 429 | unitaria | P0 | fallos tipados distintos | `captcha_session_actions_test.dart` |
| CP-MOB-PAY-CAP-005 | Pedir un servicio con captcha activo | widget | P0 | abre el desafío y manda `X-Captcha-Token` | `request_service_screen_test.dart` |
