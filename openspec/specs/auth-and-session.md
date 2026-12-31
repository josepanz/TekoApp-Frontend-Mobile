# Spec: Auth y sesión

> Leer `project.md` primero — ahí está el contrato exacto del backend (RSA, nonce, cliente
> público). Esta spec define cómo se comporta la app alrededor de ese contrato.

## Comportamiento esperado

### Login

- Pantalla de login pide email + password en texto plano (el cifrado pasa dentro de la app, nunca
  se manda plano por red).
- Flujo: `POST /auth/nonce` → cifrar `{password, nonce}` con RSA-OAEP → `POST /auth/login` con
  `{email, encryptedPassword}`.
- Rutas previas a la sesión (las de `publicClientPaths`): cabecera `X-Client-Id` (dart-define
  `CLIENT_ID`, default `tekoapp-mobile`) y **ningún** `Authorization`; con un Bearer de usuario el
  backend responde 401.
- Éxito: recibe `accessToken` + `refreshToken`, se guardan en almacenamiento seguro (ver
  `decisions.md`), navega a la pantalla principal según el modo por default (cliente).
- Error 401 (`INVALID_CREDENTIALS`): el backend responde lo mismo para correo inexistente,
  contraseña incorrecta, nonce inválido, cuenta sin contraseña (le manda el link para crearla) y
  cuenta con correo sin verificar y contraseña correcta (le reenvía la verificación). La app
  muestra un único mensaje: "Credenciales inválidas. Si recién te registraste, confirmá tu correo:
  te reenviamos el enlace. Si tu cuenta todavía no tiene contraseña, te enviamos uno para
  crearla."
- El login exige el correo verificado; el registro nunca inicia sesión.
- El éxito es `200 {login: true, accessToken}`; ya no existen `requiredNewPassword` ni el 200 con
  `login: false`.
- 401 `USER_BLOCKED` (solo llega con la contraseña correcta): mensaje de cuenta bloqueada.
- 429 `ACCOUNT_TEMPORARILY_LOCKED`: muestra el tiempo restante. Se aplica también a correos sin
  cuenta, así que el texto no afirma que se haya enviado un aviso.
- Error 5xx / sin conexión: nunca tratarlo como "credenciales inválidas" — mostrar un estado de
  "servicio no disponible, reintentá" distinto (mismo criterio que el bug ya documentado y
  corregido en `TekoApp-Web/core/auth/session.ts`: 401 y 5xx NUNCA se colapsan al mismo estado).

### Captcha

- Antes de enviar el login (también el biométrico) y el registro, la app consulta `GET
  /auth/captcha-config` → `{mode: off|shadow|enforce, siteKey, issuer, actions}`. Con `off` (o si
  no se puede leer) envía sin desafío ni cabecera; el backend es quien lo exige.
- Con `shadow` o `enforce` abre el widget de guardian en una hoja inferior, cancelable, y manda el
  token en `X-Captcha-Token`. El token es de un solo uso: cada envío resuelve uno nuevo.
- `actions.<flujo>`: nombre de la acción en guardian (si falta se usa `login` o `register`);
  `false` desactiva el desafío de ese flujo.
- 403 `CAPTCHA_REQUIRED`: "Completá la verificación de seguridad e intentá de nuevo" y reabre el
  desafío una vez por envío. 503 `CAPTCHA_UNAVAILABLE`: "La verificación de seguridad no está
  disponible; probá en unos minutos".
- Si el widget no carga (script caído, o el iframe no responde en 90 s): en `enforce` avisa y
  ofrece reintentar; en `shadow` envía sin token.
- La app no tiene recuperación de contraseña ni reenvío de correos, así que las acciones `reset` y
  `email` todavía no se usan.
- La página del widget se carga como HTML local con `baseUrl` `https://<CAPTCHA_HOST>/`
  (dart-define, default `teko-app-frontend-web.vercel.app`): ese host tiene que estar permitido en
  el sitio de guardian.

- Pago y alta de solicitudes: `actionModes.payment` y `actionModes.service_create` rigen esas acciones
  (sin `actionModes`, apagadas). El token va en `POST /payments` y `POST /services`. Ante 403 o 503 se
  muestra el mensaje de captcha y el usuario reenvía.

### Verificación en dos pasos (TOTP, opcional)

- Con MFA, `POST /auth/login` responde `{mfaRequired: true, mfaToken}` sin tokens. La app abre el
  paso `/login/mfa` (el desafío viaja en memoria, nunca en la URL) y completa con `POST
  /auth/login/mfa` `{mfaToken, code | recoveryCode}`, sin captcha. No
  manda `rememberMe`: el backend conserva el del primer paso.
- 401 `MFA_INVALID_CODE`: reintentar en el mismo paso. 401 `MFA_CHALLENGE_EXPIRED`: volver al
  formulario, pedir la contraseña de nuevo. 429: mismos mensajes que el login. Un 401 de este
  endpoint no dispara el refresh automático.
- El ingreso biométrico repite el login con contraseña, así que una cuenta con MFA **también**
  pasa por el paso del código.
- Mi perfil → "Verificación en dos pasos" (`/perfil/dos-pasos`): estado (`GET /auth/mfa`); alta
  (contraseña cifrada como en el login → QR y clave → código → códigos de recuperación); baja
  (contraseña más código o código de recuperación); códigos nuevos (código de la app).
- Los códigos de recuperación se muestran una sola vez: no se puede salir de la pantalla hasta
  marcar "Los guardé". No se persisten en el dispositivo.
- Errores de administración: `MFA_INVALID_CREDENTIALS`/`MFA_INVALID_CODE` (400), `MFA_ALREADY_ENABLED`,
  `MFA_NOT_PENDING`, `MFA_NOT_ENABLED` (409, se recarga el estado), 429 con la espera informada y
  503 `MFA_UNAVAILABLE`.

### Sesión activa

- Al abrir la app con tokens guardados: llamar `GET /auth/scope` para traer datos frescos
  (nombre, avatar, roles, permisos) — nunca decodificar el JWT localmente para esto.
- Si `GET /auth/scope` devuelve 401: los tokens están vencidos/inválidos, intentar
  `POST /auth/refresh-token` una vez; si también falla, ir a login.
- Si `GET /auth/scope` devuelve 5xx o hay error de red: mostrar estado de "sin conexión con el
  servidor", NUNCA redirigir a login (evita el mismo bug ya corregido en la web).

### Refresh automático

- Interceptor de `dio`: cualquier request que devuelva 401 (que no sea el propio login/refresh)
  dispara un refresh automático una sola vez y reintenta el request original. Si el refresh
  responde 401/403, cierra sesión localmente y navega a login; ante red caída, 429 o 5xx la
  sesión se conserva y el request muestra ese error.
- El backend rota el refresh token en cada uso: la cookie nueva la persiste el cookie jar.

### Logout

- El logout pedido por el usuario llama a `POST /auth/logout` (`X-Client-Id` + cookie `refreshToken`)
  antes de limpiar la sesión local. Es mejor esfuerzo: si falla o tarda más de 10 s, el logout
  local se completa igual y la sesión del servidor queda viva hasta que venza.
- El logout forzado (refresh rechazado) no llama al backend: la sesión ya no existe.

### Sesiones activas (dispositivos)

- La app manda `User-Agent: TekoApp/<versión> (<Android|iOS> <versión del sistema>)` en cada
  request; el backend lo guarda al iniciar y renovar la sesión.
- Desde Mi perfil, cualquier rol ve sus sesiones (`GET /auth/sessions`, última actividad primero):
  dispositivo (leído del `userAgent`), IP, última actividad y cuál es este dispositivo. La fecha
  absoluta (más de una semana) se muestra en hora de Paraguay (UTC-3).
- Cerrar otra sesión (`DELETE /auth/sessions/:id`, con confirmación). El otro dispositivo conserva
  su access token unos minutos, así que se avisa que se cierra "en unos minutos". Un 404 muestra
  "ya no está activa" y vuelve a pedir la lista.
- Cerrar la sesión de este dispositivo usa el logout de siempre (ver arriba), no el `DELETE`.
- Cerrar las demás (`POST /auth/sessions/revoke-others`, con confirmación). Un 409
  `CURRENT_SESSION_UNKNOWN` (token anterior a las sesiones por dispositivo) pide cerrar sesión y
  volver a ingresar.

### Modo cliente / profesional / admin

- Un usuario puede tener perfil de cliente y de profesional simultáneamente (mismo `Users`, ver
  `project.md`). La app debe permitir cambiar de modo sin volver a loguear — replicar el patrón
  de `TekoApp-Web` (`mode-switcher`, basado en `permissions`/existencia de perfil profesional
  provista por `GET /auth/scope`).
- Modo admin solo visible si el usuario tiene permisos de staff (`dashboard:read` u otro permiso
  admin) — mismo criterio que `isStaffUser()` en `TekoApp-Web/core/auth/permissions.ts`.

### Mi perfil (autoedición)

- Pantalla de perfil propio: editar nombre/apellido/teléfono (`PUT /auth/me`) y avatar (`POST
  /uploads/avatar` → persistir `key` vía `PUT /auth/me { avatarKey }`, ver `project.md` para por
  qué nunca se guarda la `url` presignada).
- No requiere ningún permiso especial más allá de estar autenticado.

## Casos de error a cubrir explícitamente (no opcional)

- Login con credenciales inválidas.
- Login sin conexión.
- Sesión expirada mientras se usa la app (token vence en medio de una acción) → refresh
  transparente, el usuario no debería notar nada salvo un pequeño delay.
- Refresh token también vencido → logout forzado con mensaje claro ("tu sesión expiró, volvé a
  iniciar sesión"), nunca un error críptico.
- Subida de avatar fallida (archivo muy grande, tipo no soportado) → mensaje específico, no un
  error genérico.
