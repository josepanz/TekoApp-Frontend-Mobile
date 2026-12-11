# Dinelco Checkout v2 — especificación para el adaptador de TekoApp

Fuente: documentación pública https://test-checkout.dinelco.com.py/dinelco-checkout/docs/es/checkout/ (leída el 2026-11-20).
Referencia de comportamiento (NO copiar código, es un repo interno de Bepsa):
`portal-comercios-backend/src/modules/payments-providers/services/payment-checkout-provider.service.ts`.

## Ambientes
- Test/dev: `https://test-checkout.dinelco.com.py/dinelco-checkout/api/v1` (José: también `dev-checkout.dinelco.com.py`; portal `dev-comercio.dinelco.com.py`)
- Prod: `https://checkout.dinelco.com.py/dinelco-checkout/api/v1`
- Config por env: `DINELCO_CHECKOUT_BASE_URL`, `DINELCO_CHECKOUT_API_KEY` (`di_sk_...`, con vencimiento), `DINELCO_CHECKOUT_CALLBACK_URL`. Nunca en el frontend ni commiteadas.

## Auth
`Authorization: Bearer <di_sk_...>`. 401 = key ausente, inválida o vencida; 403 = sin permiso (`payment:create`, `payment:reversal`).
`x-merchant`: no está en la doc pública; lo usa el portal multi-comercio. TekoApp es un solo comercio, así que no se manda salvo que Dinelco lo pida.

## Crear link de pago
`POST /payment-link`, body: `amount` (entero PYG > 0), `currency: "PYG"`, `description`, `metadata` (incluir `paymentReferenceId` de TekoApp), `customer?`, `expirationDate?` (ISO con zona; default 24 h), `maxPayments: 1`, `callbackUrl` (absoluta; **no admite localhost**).
Respuesta 201: `{ url, shortlinkId }`. Guardar `shortlinkId` y `url` en el Payment. Mandar `clientReferenceId` = referencia propia del pago (el callback la devuelve).

## Callback (webhook de pago)
POST JSON con `clientReferenceId`, `payment { id, status, operationNumber, authorizationCode, amount, currency, transactionDate }` y `paymentLink { shortlinkId, status }`.
**No viene firmado.** El endpoint de TekoApp debe:
1. responder 200 rápido;
2. **verificar contra la API** (`GET /checkout-session?clientReferenceId=` o `GET /checkout-session/{sessionId}`) antes de cambiar el estado;
3. ser idempotente (el mismo callback 2 veces no cambia nada);
4. considerar también `REJECTED` y `PROCESSING`, no solo `APPROVED`;
5. validar que monto y moneda coincidan con el Payment.
Estados: `payment.status` ∈ `PROCESSING | APPROVED | REJECTED | VOIDED`. Mapeo: APPROVED → `PaymentStatus.COMPLETED`, REJECTED → FAILED, PROCESSING → PENDING o PROCESSING, VOIDED → REFUNDED (total).
Conciliación: un job o un comando que consulte los Payments PENDING con `shortlinkId` y más de N minutos de antigüedad.

## Reversa
`POST /payment/reversal` con `{ operationNumber, clientReferenceId? }`. **Solo total, solo APPROVED, dentro de las 24 h.**
Repetirla devuelve `400 APPROVED_PAYMENT_NOT_FOUND_FOR_REVERSAL`.
⚠️ Conflicto con TekoApp: hoy los reembolsos son **parciales y consecutivos**, y Dinelco no hace reversas parciales ni pasadas las 24 h. → decisión de José (ver el plan).

## Cancelar link
No está documentado en la doc pública. El portal usa `DELETE /payment-link?shortlink=` (400 "already canceled" = idempotente). Confirmar con Dinelco.

## Sandbox
Tarjetas: Visa 4456530000001005 y MC 5200000000002235 (sin 3DS); Visa 4456530000001096 y MC 5200000000002151 (con 3DS). Vencimiento futuro, CVV cualquiera.
Para recibir callbacks en dev hace falta una URL pública (por ejemplo, el backend de Render dev o un túnel). En e2e local se usa el **provider fake**.

## ⭐ Modo elegido por José: CHECKOUT EMBEBIDO (iframe, sin redirigir)
Fuente: `.../docs/es/embedded-checkout/`, `/integrate/`, `/events/` y `/api-reference/checkout-session/create/`.

**Backend** — `POST /checkout-session` (Bearer; en modo integrador, también `x-merchant`):
- Body obligatorio: `amount` (entero PYG), `currency: "PYG"`, `targetOrigin` (origen u orígenes del frontend de TekoApp, separados por coma).
- Body opcional: `clientReferenceId` (SIEMPRE: la referencia del Payment), `callbackUrl`, `returnUrl`, `lineItems`, `metadata`, `customer { customerId, ... }`.
- Respuesta 201: `{ integrityToken, expirationDate, sessionId }`. Guardar `sessionId` en el Payment; el `integrityToken` se devuelve al frontend y **no se cachea ni se reutiliza**.

**Frontend** (Web; Mobile con WebView más adelante) — sin SDK, con un form POST que tiene como target un iframe:
```html
<iframe id="dinelcoCheckout" name="dinelcoCheckout"></iframe>
<form id="checkoutForm" method="POST" target="dinelcoCheckout"
      action="https://test-checkout.dinelco.com.py/d/api/checkout-session/validate">
  <input type="hidden" name="JWT" value="{integrityToken}">
</form>  <!-- form.submit() al montar -->
```
La URL del form sale de configuración (prod: `https://checkout.dinelco.com.py/d/api/checkout-session/validate`).
- Eventos por `window.postMessage`: `event.data.paymentStatus` ∈ `payment.success` (`receiptData`) | `payment.failed` (`data`). **Validar `event.origin`** contra el origen de Dinelco que dé la configuración (test: `https://test-checkout.dinelco.com.py`). El evento es SOLO para la UI.
- **Confirmación real en el backend**: callback (sin firma) → `GET /checkout-session/{sessionId}` → recién ahí `PaymentStatus.COMPLETED`. Después del evento `payment.success`, el frontend hace polling al estado del Payment de TekoApp hasta COMPLETED o FAILED (con timeout y mensaje "procesando").
- **Requisito de Dinelco**: el dominio que embebe tiene que estar AUTORIZADO (`frame-ancestors`); `targetOrigin` no lo habilita. `localhost` casi seguro no está autorizado → **en e2e local se usa un provider fake** que sirve un iframe propio que emite los mismos postMessage. Para el sandbox real hay que pedirle a Dinelco que autorice el dominio de Web dev (Vercel) y exponer el callback (backend de Render dev).
- Wallets (Click To Pay/Google Pay): HTTPS, `allow="payment ..."`, `sandbox="allow-scripts allow-same-origin allow-popups allow-forms allow-top-navigation"` y `Permissions-Policy: payment=*`. Fase posterior.

## Modo integrador (decisión de José, 2026-11-20)
Token de organización del portal (temporal) + `x-merchant: base64(JSON.stringify({riCode, sucCode}))`, con `DINELCO_MERCHANT_CODE=10736` y `DINELCO_BRANCH_CODE=1` (alternativa: 4). Con esas vars vacías se pasa a modo API key propia (solo Bearer). Credenciales solo en el `.env` local.

## Reembolsos agnósticos al proveedor (decisión de José, 2026-11-20)
La interfaz `PaymentGatewayProvider` declara **capacidades**: `{ fullRefund: boolean; partialRefund: boolean; refundWindowHours: number | null; multipleRefunds: boolean }`. Dinelco = `{ fullRefund: true, partialRefund: false, refundWindowHours: 24, multipleRefunds: false }`.
El servicio de reembolsos de TekoApp **no se limita** por el proveedor:
1. Si el proveedor puede ejecutar el reembolso pedido (tipo, ventana y si es el primero) → `gateway.refund(...)` y se registra con `method: GATEWAY`.
2. Si no puede (parcial en Dinelco, fuera de la ventana de 24 h o un 2º reembolso) → se registra como **reembolso manual** (`method: MANUAL`, estado PENDING_MANUAL → COMPLETED cuando staff confirma la transferencia), con motivo obligatorio y auditoría.
3. Las reglas de negocio actuales se mantienen (parciales consecutivos, nunca superar el total, concurrencia segura).
4. La respuesta del endpoint informa `method` y, si es manual, la razón (`PROVIDER_NO_PARTIAL`, `OUTSIDE_REFUND_WINDOW`, …), para que Web lo muestre.
Mismo criterio para las otras capacidades (por ejemplo, cancelar la sesión): la lógica pregunta la capacidad, nunca hardcodea el proveedor.

## A confirmar con Dinelco
`x-merchant`, la firma de callbacks de pago, reintentos, rate limits, cancelación de link, decimales en `amount` y la URL por defecto del comercio.
