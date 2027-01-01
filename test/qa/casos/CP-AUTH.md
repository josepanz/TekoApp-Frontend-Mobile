# CP-AUTH — Auth y sesión (e2e de widgets con Dio mockeado + flujos Maestro contra backend e2e)

Repo: Mobile (MOB). Trazabilidad: plan maestro M1 (Auth y sesión).

## CP-MOB-AUTH-001 — Login, home, Mi perfil y logout de punta a punta

| Campo | Contenido |
|---|---|
| Título | Completa el ciclo login -> home -> Mi perfil -> logout con la app real y Dio mockeado |
| Tipo / Nivel | e2e (widgets; no es Maestro) |
| Prioridad | P0 |
| Trazabilidad | M1 Auth/Sesión; nonce + RSA -> login; logout limpia la sesión |
| Precondiciones | `TekoApp` montada; Dio mockeado (nonce, login, perfil, logout); par de claves RSA generado en el test (nunca la clave real del backend); `flutter_secure_storage` y `shared_preferences` mockeados; providers de push FCM sobreescritos (no-op) |
| Pasos | 1. Abrir la app sin sesión y ver `LoginScreen`. 2. Completar email y contraseña y enviar. 3. Verificar la llegada a `HomeScreen`. 4. Navegar a Mi perfil (`ProfileScreen`). 5. Ejecutar logout. 6. Verificar el regreso a login. |
| Datos de prueba | Credenciales y respuestas simuladas definidas en el test (sin secretos reales) |
| Resultado esperado | Navegación Login -> Home -> Perfil -> Login; la sesión se limpia al cerrar sesión |
| Automatizado en | `test/e2e/login_profile_logout_test.dart` — `login -> home -> Mi perfil -> logout de punta a punta` |

Nota: el equivalente real contra backend local son los flujos Maestro CP-MOB-AUTH-003..008 de abajo.

## CP-MOB-AUTH-002 — Home expone un acceso a Mi perfil (DEF-MOB-AUTH-001)

| Campo | Contenido |
|---|---|
| Título | Home expone un acceso a Mi perfil (DEF-MOB-AUTH-001) |
| Tipo / Nivel | widget |
| Prioridad | P0 |
| Trazabilidad | M1; DEF-MOB-AUTH-001 (la ruta `/perfil` existía pero ningún widget navegaba a ella: logout y Mi perfil eran inalcanzables); id `home.home.profile_button` |
| Precondiciones | Home montada con sesión fixture |
| Pasos | 1. Montar `HomeScreen`. 2. Verificar el id semántico. 3. Tocar el ícono de perfil. |
| Datos de prueba | Usuario fixture del test |
| Resultado esperado | Navega a `/perfil` y el nodo `home.home.profile_button` existe |
| Automatizado en | `test/features/home/widgets/home_screen_test.dart` — `el ícono de perfil navega a /perfil y expone el id E2E (CP-MOB-AUTH-002)` |

## CP-MOB-AUTH-003 — Login correcto con cliente_a llega a Home

| Campo | Contenido |
|---|---|
| Título | Login correcto con cliente_a llega a Home |
| Tipo / Nivel | e2e (Maestro) |
| Prioridad | P0 |
| Trazabilidad | M1 login (nonce + RSA); smoke Mobile |
| Precondiciones | Backend e2e en `:3100` con seed (`pnpm e2e:up && pnpm e2e:seed && pnpm e2e:serve` en el repo Backend); APK debug compilado con `dart_defines.e2e.json`; dispositivo o emulador Android; `clearState` al iniciar el flujo |
| Pasos | 1. Abrir la app limpia. 2. Escribir email y contraseña. 3. Tocar Entrar. 4. Declinar el opt-in biométrico si aparece. |
| Datos de prueba | `cliente_a@e2e.tekoapp.local` / `E2e-Passw0rd!` |
| Resultado esperado | Home visible con `Hola, Cliente` y el CTA `home.home.request_service_cta` |
| Automatizado en | Automatizado en: `.maestro/m1-login-ok.yaml`. Estado: **pendiente de ejecución: sin dispositivo** |

## CP-MOB-AUTH-004 — Rechaza login con credenciales inválidas

| Campo | Contenido |
|---|---|
| Título | Rechaza login con credenciales inválidas |
| Tipo / Nivel | e2e (Maestro) |
| Prioridad | P0 |
| Trazabilidad | M1 matriz de error de auth |
| Precondiciones | Backend e2e en `:3100` con seed (`pnpm e2e:up && pnpm e2e:seed && pnpm e2e:serve` en el repo Backend); APK debug compilado con `dart_defines.e2e.json`; dispositivo o emulador Android; `clearState` al iniciar el flujo |
| Pasos | 1. Abrir la app limpia. 2. Email de cliente_a con contraseña incorrecta. 3. Tocar Entrar. |
| Datos de prueba | `cliente_a@e2e.tekoapp.local` / `Contrasena-Incorrecta-1` |
| Resultado esperado | `auth.login.error_message` visible con `Credenciales inválidas. Si recién te registraste, …`; no se llega a Home |
| Automatizado en | Automatizado en: `.maestro/m1-login-invalido.yaml`. Estado: **pendiente de ejecución: sin dispositivo** |

## CP-MOB-AUTH-005 — Registra un usuario nuevo

| Campo | Contenido |
|---|---|
| Título | Registra un usuario nuevo |
| Tipo / Nivel | e2e (Maestro) |
| Prioridad | P1 |
| Trazabilidad | M1 registro |
| Precondiciones | Backend e2e en `:3100` con seed (`pnpm e2e:up && pnpm e2e:seed && pnpm e2e:serve` en el repo Backend); APK debug compilado con `dart_defines.e2e.json`; dispositivo o emulador Android; `clearState` al iniciar el flujo |
| Pasos | 1. Ir a Crear cuenta desde Login. 2. Completar nombre, apellido, email, teléfono y contraseña (dos veces). 3. Aceptar términos. 4. Enviar. |
| Datos de prueba | Email generado por JS de Maestro: `maestro_<epoch>@e2e.tekoapp.local`; contraseña `E2e-Passw0rd!` |
| Resultado esperado | Vuelve a Login con el aviso `Revisá tu correo ...`: hay que confirmarlo antes de iniciar sesión (igual si el correo ya tenía cuenta) |
| Automatizado en | Automatizado en: `.maestro/m1-registro.yaml`. Estado: **pendiente de ejecución: sin dispositivo** |

## CP-MOB-AUTH-006 — Cierra sesión y vuelve a Login

| Campo | Contenido |
|---|---|
| Título | Cierra sesión y vuelve a Login |
| Tipo / Nivel | e2e (Maestro) |
| Prioridad | P0 |
| Trazabilidad | M1 logout invalida la sesión |
| Precondiciones | Backend e2e en `:3100` con seed (`pnpm e2e:up && pnpm e2e:seed && pnpm e2e:serve` en el repo Backend); APK debug compilado con `dart_defines.e2e.json`; dispositivo o emulador Android; `clearState` al iniciar el flujo; depende de CP-MOB-AUTH-002 (acceso a perfil) |
| Pasos | 1. Login. 2. Tocar el ícono de perfil. 3. Bajar hasta Cerrar sesión y tocarlo. |
| Datos de prueba | `cliente_a@e2e.tekoapp.local` / `E2e-Passw0rd!` |
| Resultado esperado | Pantalla de Login visible; Home ya no es accesible |
| Automatizado en | Automatizado en: `.maestro/m1-logout.yaml`. Estado: **pendiente de ejecución: sin dispositivo** |

## CP-MOB-AUTH-007 — Cambia de modo cliente a profesional y vuelve

| Campo | Contenido |
|---|---|
| Título | Cambia de modo cliente a profesional y vuelve |
| Tipo / Nivel | e2e (Maestro) |
| Prioridad | P1 |
| Trazabilidad | M1 cambio de modo |
| Precondiciones | Backend e2e en `:3100` con seed (`pnpm e2e:up && pnpm e2e:seed && pnpm e2e:serve` en el repo Backend); APK debug compilado con `dart_defines.e2e.json`; dispositivo o emulador Android; `clearState` al iniciar el flujo; usuario con perfil profesional aprobado |
| Pasos | 1. Login como pro_aprobado. 2. Tocar el ícono de modo profesional. 3. Verificar Modo profesional. 4. Tocar Volver a modo cliente. |
| Datos de prueba | `pro_aprobado@e2e.tekoapp.local` / `E2e-Passw0rd!` |
| Resultado esperado | Se ve `professional.home.online_switch` en modo profesional y Home de cliente al volver |
| Automatizado en | Automatizado en: `.maestro/m1-cambio-modo.yaml`. Estado: **pendiente de ejecución: sin dispositivo** |

## CP-MOB-AUTH-008 — La sesión persiste tras reabrir la app

| Campo | Contenido |
|---|---|
| Título | La sesión persiste tras reabrir la app |
| Tipo / Nivel | e2e (Maestro) |
| Prioridad | P0 |
| Trazabilidad | M1 persistencia de sesión (refresh token en secure storage) |
| Precondiciones | Backend e2e en `:3100` con seed (`pnpm e2e:up && pnpm e2e:seed && pnpm e2e:serve` en el repo Backend); APK debug compilado con `dart_defines.e2e.json`; dispositivo o emulador Android; `clearState` al iniciar el flujo |
| Pasos | 1. Login. 2. Cerrar la app (`stopApp`). 3. Reabrir sin limpiar estado. |
| Datos de prueba | `cliente_a@e2e.tekoapp.local` / `E2e-Passw0rd!` |
| Resultado esperado | Entra directo a Home sin pasar por Login |
| Automatizado en | Automatizado en: `.maestro/m1-sesion-persistida.yaml`. Estado: **pendiente de ejecución: sin dispositivo** |

## CP-MOB-AUTH-009 — El logout revoca la sesión en el backend antes de limpiar la local

| Campo | Contenido |
|---|---|
| Título | El logout revoca la sesión en el backend antes de limpiar la local |
| Tipo / Nivel | unitaria / integración |
| Prioridad | P0 |
| Trazabilidad | Ola AUTH-1: sesiones por dispositivo y rotación del refresh token |
| Precondiciones | Sesión iniciada; backend simulado, secure storage en memoria |
| Pasos | 1. Tocar Cerrar sesión. |
| Datos de prueba | Tokens ficticios del test |
| Resultado esperado | `POST /auth/logout` con la cookie `refreshToken` y sin `Authorization`, después limpieza local y Login |
| Automatizado en | `test/features/auth/data/auth_repository_test.dart` (grupo `revokeSession`), `test/core/auth/session_provider_test.dart`, `test/e2e/login_profile_logout_test.dart` |

## CP-MOB-AUTH-010 — El logout local se completa aunque el backend no responda

| Campo | Contenido |
|---|---|
| Título | El logout local se completa aunque el backend no responda |
| Tipo / Nivel | unitaria / integración |
| Prioridad | P0 |
| Trazabilidad | Ola AUTH-1: sesiones por dispositivo y rotación del refresh token |
| Precondiciones | Sin red, 401, 500 o backend lento; backend simulado, secure storage en memoria |
| Pasos | 1. Tocar Cerrar sesión. |
| Datos de prueba | Tokens ficticios del test |
| Resultado esperado | No lanza, cancela a los 10 s y queda en Login |
| Automatizado en | `test/features/auth/data/auth_repository_test.dart` — `no lanza si el backend falla`, `cancela el pedido si el backend no responde a tiempo` |

## CP-MOB-AUTH-011 — Una sesión vencida cierra la app sin llamar al logout

| Campo | Contenido |
|---|---|
| Título | Una sesión vencida cierra la app sin llamar al logout |
| Tipo / Nivel | unitaria / integración |
| Prioridad | P0 |
| Trazabilidad | Ola AUTH-1: sesiones por dispositivo y rotación del refresh token |
| Precondiciones | Sesión iniciada; refresh rechazado; backend simulado, secure storage en memoria |
| Pasos | 1. Cualquier request autenticado. |
| Datos de prueba | Tokens ficticios del test |
| Resultado esperado | Limpieza local y Login; no se llama `/auth/logout` |
| Automatizado en | `test/core/auth/session_provider_test.dart` |

## CP-MOB-AUTH-012 — La cookie rotada se usa en el siguiente refresh

| Campo | Contenido |
|---|---|
| Título | La cookie rotada se usa en el siguiente refresh |
| Tipo / Nivel | unitaria / integración |
| Prioridad | P0 |
| Trazabilidad | Ola AUTH-1: sesiones por dispositivo y rotación del refresh token |
| Precondiciones | Cookie `refresh-0` guardada; backend simulado, secure storage en memoria |
| Pasos | 1. Vencer el access token dos veces. |
| Datos de prueba | Tokens ficticios del test |
| Resultado esperado | Se envían `refresh-0` y luego `refresh-1`; el reintento usa el access token nuevo |
| Automatizado en | `test/core/auth/refresh_token_interceptor_test.dart` |

## CP-MOB-AUTH-013 — La cookie rotada sobrevive al reinicio

| Campo | Contenido |
|---|---|
| Título | La cookie rotada sobrevive al reinicio |
| Tipo / Nivel | unitaria / integración |
| Prioridad | P0 |
| Trazabilidad | Ola AUTH-1: sesiones por dispositivo y rotación del refresh token |
| Precondiciones | Un refresh ya hecho; backend simulado, secure storage en memoria |
| Pasos | 1. Recrear cliente y cookie jar; vencer el token. |
| Datos de prueba | Tokens ficticios del test |
| Resultado esperado | Se envía la cookie rotada |
| Automatizado en | `test/core/auth/refresh_token_interceptor_test.dart` |

## CP-MOB-AUTH-014 — Refresh 401 con requests en paralelo

| Campo | Contenido |
|---|---|
| Título | Refresh 401 con requests en paralelo |
| Tipo / Nivel | unitaria / integración |
| Prioridad | P0 |
| Trazabilidad | Ola AUTH-1: sesiones por dispositivo y rotación del refresh token |
| Precondiciones | Refresh responde 401; backend simulado, secure storage en memoria |
| Pasos | 1. Dos requests a la vez. |
| Datos de prueba | Tokens ficticios del test |
| Resultado esperado | Ambos reciben 401, se borra el token y se avisa una vez |
| Automatizado en | `test/core/auth/refresh_token_interceptor_test.dart` |

## CP-MOB-AUTH-015 — Refresh 429 o 500 no cierra la sesión

| Campo | Contenido |
|---|---|
| Título | Refresh 429 o 500 no cierra la sesión |
| Tipo / Nivel | unitaria / integración |
| Prioridad | P0 |
| Trazabilidad | Ola AUTH-1: sesiones por dispositivo y rotación del refresh token |
| Precondiciones | Refresh responde 429 o 500; backend simulado, secure storage en memoria |
| Pasos | 1. Un request autenticado. |
| Datos de prueba | Tokens ficticios del test |
| Resultado esperado | Llega ese error; el token se conserva |
| Automatizado en | `test/core/auth/refresh_token_interceptor_test.dart` |

## CP-MOB-AUTH-016 — Un reintento fallido no borra el token nuevo

| Campo | Contenido |
|---|---|
| Título | Un reintento fallido no borra el token nuevo |
| Tipo / Nivel | unitaria / integración |
| Prioridad | P1 |
| Trazabilidad | Ola AUTH-1: sesiones por dispositivo y rotación del refresh token |
| Precondiciones | Refresh correcto; el reintento da 500; backend simulado, secure storage en memoria |
| Pasos | 1. Un request autenticado. |
| Datos de prueba | Tokens ficticios del test |
| Resultado esperado | Llega el 500; el token nuevo se conserva |
| Automatizado en | `test/core/auth/refresh_token_interceptor_test.dart` |

## CP-MOB-AUTH-017 — Un 401 persistente no entra en bucle

| Campo | Contenido |
|---|---|
| Título | Un 401 persistente no entra en bucle |
| Tipo / Nivel | unitaria / integración |
| Prioridad | P1 |
| Trazabilidad | Ola AUTH-1: sesiones por dispositivo y rotación del refresh token |
| Precondiciones | El reintento vuelve a dar 401; backend simulado, secure storage en memoria |
| Pasos | 1. Un request autenticado. |
| Datos de prueba | Tokens ficticios del test |
| Resultado esperado | Un solo refresh |
| Automatizado en | `test/core/auth/refresh_token_interceptor_test.dart` |

## CP-MOB-AUTH-018 — Nombra cada dispositivo a partir de su User-Agent

| Campo | Contenido |
|---|---|
| Título | Nombra cada dispositivo a partir de su User-Agent |
| Tipo / Nivel | unitaria |
| Prioridad | P2 |
| Trazabilidad | AUTH-1: sesiones por dispositivo; `openspec/specs/auth-and-session.md` |
| Precondiciones | Ninguna |
| Pasos | 1. Leer User-Agents de Android, iOS, app Dart y navegadores. |
| Datos de prueba | Sesiones ficticias definidas en el test |
| Resultado esperado | Nombre legible en el idioma activo; si no se reconoce, "Dispositivo desconocido" |
| Automatizado en | `test/features/auth/models/device_description_test.dart`, `test/features/auth/widgets/session_labels_test.dart` |

## CP-MOB-AUTH-019 — Muestra la última actividad relativa según el idioma

| Campo | Contenido |
|---|---|
| Título | Muestra la última actividad relativa según el idioma |
| Tipo / Nivel | unitaria |
| Prioridad | P2 |
| Trazabilidad | AUTH-1: sesiones por dispositivo; `openspec/specs/auth-and-session.md` |
| Precondiciones | Catálogos es/en |
| Pasos | 1. Formatear actividades de segundos a semanas. |
| Datos de prueba | Sesiones ficticias definidas en el test |
| Resultado esperado | Tiempo transcurrido; desde 7 días, fecha en hora de Paraguay (UTC-3) |
| Automatizado en | `test/features/auth/widgets/session_labels_test.dart` |

## CP-MOB-AUTH-020 — Lista las sesiones con estados de carga, vacío y error

| Campo | Contenido |
|---|---|
| Título | Lista las sesiones con estados de carga, vacío y error |
| Tipo / Nivel | widget / unitaria |
| Prioridad | P1 |
| Trazabilidad | AUTH-1: sesiones por dispositivo; `openspec/specs/auth-and-session.md` |
| Precondiciones | Sesión iniciada; backend simulado |
| Pasos | 1. Mi perfil → Sesiones activas. 2. Deslizar para actualizar. |
| Datos de prueba | Sesiones ficticias definidas en el test |
| Resultado esperado | Dispositivo, IP, última actividad y "Este dispositivo"; reintento ante error; la lista se vuelve a pedir al deslizar |
| Automatizado en | `test/features/auth/data/sessions_repository_test.dart`, `test/features/auth/widgets/sessions_screen_test.dart` |

## CP-MOB-AUTH-021 — Cierra la sesión de otro dispositivo con confirmación

| Campo | Contenido |
|---|---|
| Título | Cierra la sesión de otro dispositivo con confirmación |
| Tipo / Nivel | widget / unitaria |
| Prioridad | P1 |
| Trazabilidad | AUTH-1: sesiones por dispositivo; `openspec/specs/auth-and-session.md` |
| Precondiciones | Dos sesiones activas |
| Pasos | 1. Tocar "Cerrar sesión" en la otra. 2. Confirmar (o cancelar). |
| Datos de prueba | Sesiones ficticias definidas en el test |
| Resultado esperado | Cancelar no llama al backend; confirmar llama `DELETE /auth/sessions/:id`, avisa "en unos minutos" y recarga |
| Automatizado en | `test/features/auth/providers/sessions_providers_test.dart`, `test/features/auth/widgets/sessions_screen_test.dart` |

## CP-MOB-AUTH-022 — Avisa cuando la sesión ya no está activa

| Campo | Contenido |
|---|---|
| Título | Avisa cuando la sesión ya no está activa |
| Tipo / Nivel | widget / unitaria |
| Prioridad | P1 |
| Trazabilidad | AUTH-1: sesiones por dispositivo; `openspec/specs/auth-and-session.md` |
| Precondiciones | El backend responde 404 |
| Pasos | 1. Cerrar una sesión y confirmar. |
| Datos de prueba | Sesiones ficticias definidas en el test |
| Resultado esperado | "Esa sesión ya no está activa" y la lista se recarga |
| Automatizado en | `test/features/auth/data/sessions_repository_test.dart`, `test/features/auth/widgets/sessions_screen_test.dart` |

## CP-MOB-AUTH-023 — Cierra las demás sesiones

| Campo | Contenido |
|---|---|
| Título | Cierra las demás sesiones |
| Tipo / Nivel | widget / unitaria |
| Prioridad | P1 |
| Trazabilidad | AUTH-1: sesiones por dispositivo; `openspec/specs/auth-and-session.md` |
| Precondiciones | Más de una sesión; variante con 409 `CURRENT_SESSION_UNKNOWN` |
| Pasos | 1. Tocar "Cerrar las demás sesiones". 2. Confirmar. |
| Datos de prueba | Sesiones ficticias definidas en el test |
| Resultado esperado | Muestra cuántas se cerraron; con 409 sugiere cerrar sesión y volver a ingresar |
| Automatizado en | `test/features/auth/data/sessions_repository_test.dart`, `test/features/auth/providers/sessions_providers_test.dart`, `test/features/auth/widgets/sessions_screen_test.dart` |

## CP-MOB-AUTH-024 — Cerrar la sesión de este dispositivo usa el logout

| Campo | Contenido |
|---|---|
| Título | Cerrar la sesión de este dispositivo usa el logout |
| Tipo / Nivel | widget |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: sesiones por dispositivo; `openspec/specs/auth-and-session.md` |
| Precondiciones | Sesión iniciada |
| Pasos | 1. Cerrar la sesión marcada "Este dispositivo" y confirmar. |
| Datos de prueba | Sesiones ficticias definidas en el test |
| Resultado esperado | Revoca y limpia por el logout existente; no llama `DELETE` |
| Automatizado en | `test/features/auth/widgets/sessions_screen_test.dart` |

## CP-MOB-AUTH-025 — La pantalla se muestra en español e inglés

| Campo | Contenido |
|---|---|
| Título | La pantalla se muestra en español e inglés |
| Tipo / Nivel | widget |
| Prioridad | P3 |
| Trazabilidad | AUTH-1: sesiones por dispositivo; `openspec/specs/auth-and-session.md` |
| Precondiciones | Locale es y en |
| Pasos | 1. Abrir la pantalla en cada idioma. |
| Datos de prueba | Sesiones ficticias definidas en el test |
| Resultado esperado | Textos del catálogo en el idioma activo |
| Automatizado en | `test/features/auth/widgets/sessions_screen_test.dart` |

## CP-MOB-AUTH-026 — Mi perfil da acceso a Sesiones activas

| Campo | Contenido |
|---|---|
| Título | Mi perfil da acceso a Sesiones activas |
| Tipo / Nivel | widget |
| Prioridad | P1 |
| Trazabilidad | AUTH-1: sesiones por dispositivo; `openspec/specs/auth-and-session.md` |
| Precondiciones | Sesión iniciada con cualquier rol |
| Pasos | 1. Mi perfil → "Sesiones activas y dispositivos". |
| Datos de prueba | Sesiones ficticias definidas en el test |
| Resultado esperado | Se abre la pantalla de sesiones |
| Automatizado en | `test/features/profile/widgets/profile_screen_test.dart` |

## CP-MOB-AUTH-027 — La app se identifica con su propio User-Agent

| Campo | Contenido |
|---|---|
| Título | La app se identifica con su propio User-Agent |
| Tipo / Nivel | unitaria |
| Prioridad | P1 |
| Trazabilidad | AUTH-1: sesiones por dispositivo; `openspec/specs/auth-and-session.md` |
| Precondiciones | Adaptador HTTP falso |
| Pasos | 1. Hacer requests con el cliente de API. |
| Datos de prueba | Versiones ficticias |
| Resultado esperado | `User-Agent: TekoApp/<versión> (<sistema> <versión>)` en cada request, solo ASCII; la pantalla de sesiones lo reconoce como app |
| Automatizado en | `test/core/api_client/user_agent_interceptor_test.dart`, `test/features/auth/models/device_description_test.dart` |

## CP-MOB-AUTH-028 — El login fallido muestra un único mensaje

| Campo | Contenido |
|---|---|
| Título | El login fallido muestra un único mensaje |
| Tipo / Nivel | widget / unitaria |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: anti enumeración; `openspec/specs/auth-and-session.md`, `user-registration-and-account-recovery.md` |
| Precondiciones | Backend simulado con 401 `INVALID_CREDENTIALS` |
| Pasos | 1. Intentar ingresar. |
| Datos de prueba | Datos ficticios del test |
| Resultado esperado | Mismo texto para cualquier causa, incluida la cuenta sin verificar; pide confirmar el correo; `USER_BLOCKED` mantiene su mensaje |
| Automatizado en | `test/features/auth/widgets/login_screen_test.dart`, `test/features/auth/data/auth_repository_test.dart` |

## CP-MOB-AUTH-029 — El registro acepta el 202 sin datos del usuario

| Campo | Contenido |
|---|---|
| Título | El registro acepta el 202 sin datos del usuario |
| Tipo / Nivel | unitaria |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: anti enumeración; `openspec/specs/auth-and-session.md`, `user-registration-and-account-recovery.md` |
| Precondiciones | `POST /onboarding` responde 202 `{accepted, message}` |
| Pasos | 1. Registrarse. |
| Datos de prueba | Datos ficticios del test |
| Resultado esperado | Termina sin error y sin leer `referenceId` |
| Automatizado en | `test/features/auth/data/auth_repository_test.dart` — `completa con el 202, que no trae datos del usuario` |

## CP-MOB-AUTH-030 — El registro siempre pide revisar el correo

| Campo | Contenido |
|---|---|
| Título | El registro siempre pide revisar el correo |
| Tipo / Nivel | widget |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: anti enumeración; `openspec/specs/auth-and-session.md`, `user-registration-and-account-recovery.md` |
| Precondiciones | Repositorio simulado |
| Pasos | 1. Completar el formulario. 2. Enviar. |
| Datos de prueba | Datos ficticios del test |
| Resultado esperado | Aviso de revisar y confirmar el correo antes de iniciar sesión, vuelta a Login sin sesión; no existe "ese email ya está registrado" |
| Automatizado en | `test/features/auth/widgets/register_screen_test.dart` |

## CP-MOB-AUTH-031 — Lee la configuración del captcha y cae a off ante respuestas inválidas

| Campo | Contenido |
|---|---|
| Título | Lee la configuración del captcha y cae a off ante respuestas inválidas |
| Tipo / Nivel | unitaria |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: captcha; `openspec/specs/auth-and-session.md`, sección Captcha |
| Precondiciones | Dio mockeado |
| Pasos | 1. Leer `GET /auth/captcha-config` en cada modo, con error y con formas inesperadas. |
| Datos de prueba | Datos ficticios del test (`sk_test`, `https://guardian.test`) |
| Resultado esperado | `off`, issuer sin https o error no piden desafío; `shadow`/`enforce` piden la acción del flujo |
| Automatizado en | `test/core/captcha/captcha_config_test.dart` |

## CP-MOB-AUTH-032 — Arma la página del widget y valida los mensajes del canal

| Campo | Contenido |
|---|---|
| Título | Arma la página del widget y valida los mensajes del canal |
| Tipo / Nivel | unitaria |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: captcha; `openspec/specs/auth-and-session.md`, sección Captcha |
| Precondiciones | Ninguna |
| Pasos | 1. Generar la página. 2. Parsear mensajes. |
| Datos de prueba | Datos ficticios del test (`sk_test`, `https://guardian.test`) |
| Resultado esperado | Carga `api.js` del issuer; los valores quedan escapados; solo se acepta un token ASCII visible |
| Automatizado en | `test/core/captcha/captcha_page_test.dart` |

## CP-MOB-AUTH-033 — Envía el token en X-Captcha-Token solo si hubo desafío

| Campo | Contenido |
|---|---|
| Título | Envía el token en X-Captcha-Token solo si hubo desafío |
| Tipo / Nivel | unitaria |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: captcha; `openspec/specs/auth-and-session.md`, sección Captcha |
| Precondiciones | Dio mockeado |
| Pasos | 1. Login y registro con y sin token. |
| Datos de prueba | Datos ficticios del test (`sk_test`, `https://guardian.test`) |
| Resultado esperado | Cabecera presente con token y ausente sin él |
| Automatizado en | `test/features/auth/data/auth_repository_captcha_test.dart` |

## CP-MOB-AUTH-034 — Distingue CAPTCHA_REQUIRED y CAPTCHA_UNAVAILABLE

| Campo | Contenido |
|---|---|
| Título | Distingue CAPTCHA_REQUIRED y CAPTCHA_UNAVAILABLE |
| Tipo / Nivel | unitaria |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: captcha; `openspec/specs/auth-and-session.md`, sección Captcha |
| Precondiciones | Dio mockeado responde 403 o 503 |
| Pasos | 1. Login y registro. |
| Datos de prueba | Datos ficticios del test (`sk_test`, `https://guardian.test`) |
| Resultado esperado | Fallas propias para cada código |
| Automatizado en | `test/features/auth/data/auth_repository_captcha_test.dart` |

## CP-MOB-AUTH-035 — Resuelve el desafío antes de enviar y no lo pide con mode off

| Campo | Contenido |
|---|---|
| Título | Resuelve el desafío antes de enviar y no lo pide con mode off |
| Tipo / Nivel | widget |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: captcha; `openspec/specs/auth-and-session.md`, sección Captcha |
| Precondiciones | Repositorio, configuración y vista del captcha falsos |
| Pasos | 1. Enviar el login en `off` y en `enforce`. |
| Datos de prueba | Datos ficticios del test (`sk_test`, `https://guardian.test`) |
| Resultado esperado | `off` envía sin token; `enforce` envía tras resolver |
| Automatizado en | `test/features/auth/widgets/auth_captcha_test.dart` |

## CP-MOB-AUTH-036 — Cancelar el desafío no envía el formulario

| Campo | Contenido |
|---|---|
| Título | Cancelar el desafío no envía el formulario |
| Tipo / Nivel | widget |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: captcha; `openspec/specs/auth-and-session.md`, sección Captcha |
| Precondiciones | Repositorio, configuración y vista del captcha falsos |
| Pasos | 1. Enviar. 2. Cancelar. |
| Datos de prueba | Datos ficticios del test (`sk_test`, `https://guardian.test`) |
| Resultado esperado | No hay envío y el botón queda habilitado |
| Automatizado en | `test/features/auth/widgets/auth_captcha_test.dart` |

## CP-MOB-AUTH-037 — Reabre el desafío una sola vez ante CAPTCHA_REQUIRED

| Campo | Contenido |
|---|---|
| Título | Reabre el desafío una sola vez ante CAPTCHA_REQUIRED |
| Tipo / Nivel | widget |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: captcha; `openspec/specs/auth-and-session.md`, sección Captcha |
| Precondiciones | Repositorio, configuración y vista del captcha falsos; el envío responde 403 |
| Pasos | 1. Enviar y resolver dos veces. |
| Datos de prueba | Datos ficticios del test (`sk_test`, `https://guardian.test`) |
| Resultado esperado | Aviso, token nuevo en el reintento y sin tercer intento automático (login y registro) |
| Automatizado en | `test/features/auth/widgets/auth_captcha_test.dart` |

## CP-MOB-AUTH-038 — Informa captcha no disponible y permite reintentar la carga

| Campo | Contenido |
|---|---|
| Título | Informa captcha no disponible y permite reintentar la carga |
| Tipo / Nivel | widget |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: captcha; `openspec/specs/auth-and-session.md`, sección Captcha |
| Precondiciones | Repositorio, configuración y vista del captcha falsos |
| Pasos | 1. Responder 503. 2. Simular que el widget no carga en `enforce` y en `shadow`. |
| Datos de prueba | Datos ficticios del test (`sk_test`, `https://guardian.test`) |
| Resultado esperado | 503: mensaje sin reabrir; `enforce`: reintento; `shadow`: envía sin token |
| Automatizado en | `test/features/auth/widgets/auth_captcha_test.dart` |

## CP-MOB-AUTH-039 — El login biométrico también resuelve el captcha

| Campo | Contenido |
|---|---|
| Título | El login biométrico también resuelve el captcha |
| Tipo / Nivel | widget |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: captcha; `openspec/specs/auth-and-session.md`, sección Captcha |
| Precondiciones | Repositorio, configuración y vista del captcha falsos; biometría simulada |
| Pasos | 1. Ingresar con huella. 2. Resolver. 3. Repetir con el envío respondiendo 403. |
| Datos de prueba | Datos ficticios del test (`sk_test`, `https://guardian.test`) |
| Resultado esperado | El login repetido lleva el token; ante 403 reabre una vez sin volver a pedir la huella |
| Automatizado en | `test/features/auth/widgets/auth_captcha_test.dart` |

## CP-MOB-AUTH-040 — Resuelve el desafío real de guardian en un dispositivo

| Campo | Contenido |
|---|---|
| Título | Resuelve el desafío real de guardian en un dispositivo |
| Tipo / Nivel | e2e manual (pendiente, sin ejecutar) |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: captcha; `openspec/specs/auth-and-session.md`, sección Captcha |
| Precondiciones | Android e iOS físicos, backend con `shadow` o `enforce`, host de `CAPTCHA_HOST` permitido en el sitio de guardian |
| Pasos | 1. Enviar login y registro. 2. Resolver el desafío. 3. Repetir con el host no permitido. |
| Datos de prueba | Datos ficticios del test (`sk_test`, `https://guardian.test`) |
| Resultado esperado | El widget se ve y entrega el token; con host no permitido aparece el aviso a los 90 s |
| Automatizado en | Manual |

## CP-MOB-AUTH-041 — Con MFA el login no guarda tokens y devuelve el desafío

| Campo | Contenido |
|---|---|
| Título | Con MFA el login no guarda tokens y devuelve el desafío |
| Tipo / Nivel | unitaria |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | Login con `mfaRequired` |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | Devuelve `mfaToken`; no se escribe ningún token |
| Automatizado en | `test/features/auth/data/auth_repository_mfa_test.dart` |

## CP-MOB-AUTH-042 — El segundo paso va sin Authorization y abre la sesión

| Campo | Contenido |
|---|---|
| Título | El segundo paso va sin Authorization y abre la sesión |
| Tipo / Nivel | unitaria |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | Enviar código o código de recuperación |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | Body con uno solo; se guarda el accessToken |
| Automatizado en | `test/features/auth/data/auth_repository_mfa_test.dart` |

## CP-MOB-AUTH-043 — Los errores del segundo paso se distinguen

| Campo | Contenido |
|---|---|
| Título | Los errores del segundo paso se distinguen |
| Tipo / Nivel | unitaria |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | Responder 401, 429, 503 y sin red |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | Cada uno produce su fallo |
| Automatizado en | `test/features/auth/data/auth_repository_mfa_test.dart` |

## CP-MOB-AUTH-044 — Un 401 del segundo paso no dispara refresh

| Campo | Contenido |
|---|---|
| Título | Un 401 del segundo paso no dispara refresh |
| Tipo / Nivel | unitaria |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | 401 en `/auth/login/mfa` |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | No se llama a refresh-token |
| Automatizado en | `test/core/auth/refresh_token_interceptor_test.dart` |

## CP-MOB-AUTH-045 — Lee el estado, da de alta y obtiene códigos

| Campo | Contenido |
|---|---|
| Título | Lee el estado, da de alta y obtiene códigos |
| Tipo / Nivel | unitaria |
| Prioridad | P1 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | Estado, enroll, confirm y regenerar |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | Contrato respetado; contraseña cifrada |
| Automatizado en | `test/features/auth/data/mfa_repository_test.dart` |

## CP-MOB-AUTH-046 — Desactiva con un solo segundo factor

| Campo | Contenido |
|---|---|
| Título | Desactiva con un solo segundo factor |
| Tipo / Nivel | unitaria |
| Prioridad | P1 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | Desactivar con código y con recuperación |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | Body con uno solo |
| Automatizado en | `test/features/auth/data/mfa_repository_test.dart` |

## CP-MOB-AUTH-047 — Clasifica los errores de administración

| Campo | Contenido |
|---|---|
| Título | Clasifica los errores de administración |
| Tipo / Nivel | unitaria |
| Prioridad | P1 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | 400, 409, 429, 503, 500 y sin red |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | Fallo específico; espera tomada de details o Retry-After |
| Automatizado en | `test/features/auth/data/mfa_repository_test.dart` |

## CP-MOB-AUTH-048 — Pide el código y recién entonces entra

| Campo | Contenido |
|---|---|
| Título | Pide el código y recién entonces entra |
| Tipo / Nivel | widget |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | Login, ver el paso, enviar 6 dígitos |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | Teclado numérico, autofill y llegada a home |
| Automatizado en | `test/features/auth/widgets/mfa_login_test.dart` |

## CP-MOB-AUTH-049 — Ingresa con código de recuperación

| Campo | Contenido |
|---|---|
| Título | Ingresa con código de recuperación |
| Tipo / Nivel | widget |
| Prioridad | P1 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | Cambiar de modo y enviar |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | Se manda `recoveryCode` |
| Automatizado en | `test/features/auth/widgets/mfa_login_test.dart` |

## CP-MOB-AUTH-050 — Código incorrecto, bloqueo o sin red dejan reintentar

| Campo | Contenido |
|---|---|
| Título | Código incorrecto, bloqueo o sin red dejan reintentar |
| Tipo / Nivel | widget |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | Enviar un código rechazado |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | Sigue en el paso con el mensaje |
| Automatizado en | `test/features/auth/widgets/mfa_login_test.dart` |

## CP-MOB-AUTH-051 — Desafío vencido vuelve a la contraseña

| Campo | Contenido |
|---|---|
| Título | Desafío vencido vuelve a la contraseña |
| Tipo / Nivel | widget |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | Responder `MFA_CHALLENGE_EXPIRED` |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | Formulario con aviso y contraseña vacía |
| Automatizado en | `test/features/auth/widgets/mfa_login_test.dart` |

## CP-MOB-AUTH-052 — Biometría con MFA: pide código; el opt-in funciona tras MFA

| Campo | Contenido |
|---|---|
| Título | Biometría con MFA: pide código; el opt-in funciona tras MFA |
| Tipo / Nivel | widget |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | Activar opt-in tras MFA; ingresar con biometría |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | Se guarda el opt-in; la biometría pasa por el código |
| Automatizado en | `test/features/auth/widgets/mfa_login_test.dart` |

## CP-MOB-AUTH-053 — Activa la verificación de punta a punta

| Campo | Contenido |
|---|---|
| Título | Activa la verificación de punta a punta |
| Tipo / Nivel | widget |
| Prioridad | P1 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | Contraseña, QR, código, guardar códigos |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | No se sale sin confirmar "Los guardé" |
| Automatizado en | `test/features/auth/widgets/two_step_verification_screen_test.dart` |

## CP-MOB-AUTH-054 — Avisa si no hay app autenticadora

| Campo | Contenido |
|---|---|
| Título | Avisa si no hay app autenticadora |
| Tipo / Nivel | widget |
| Prioridad | P2 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | Abrir `otpauth://` sin app |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | Aviso de error |
| Automatizado en | `test/features/auth/widgets/two_step_verification_screen_test.dart` |

## CP-MOB-AUTH-055 — Contraseña incorrecta o alta vencida

| Campo | Contenido |
|---|---|
| Título | Contraseña incorrecta o alta vencida |
| Tipo / Nivel | widget |
| Prioridad | P1 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | Rechazos en enroll y confirm |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | Mensaje y vuelta al inicio |
| Automatizado en | `test/features/auth/widgets/two_step_verification_screen_test.dart` |

## CP-MOB-AUTH-056 — Desactiva y genera códigos nuevos

| Campo | Contenido |
|---|---|
| Título | Desactiva y genera códigos nuevos |
| Tipo / Nivel | widget |
| Prioridad | P1 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | Completar cada formulario |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | Estado actualizado o códigos nuevos |
| Automatizado en | `test/features/auth/widgets/two_step_verification_screen_test.dart` |

## CP-MOB-AUTH-057 — Demasiados intentos informa la espera

| Campo | Contenido |
|---|---|
| Título | Demasiados intentos informa la espera |
| Tipo / Nivel | widget |
| Prioridad | P1 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | 429 al desactivar |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | Muestra los minutos |
| Automatizado en | `test/features/auth/widgets/two_step_verification_screen_test.dart` |

## CP-MOB-AUTH-058 — Error al leer el estado permite reintentar

| Campo | Contenido |
|---|---|
| Título | Error al leer el estado permite reintentar |
| Tipo / Nivel | widget |
| Prioridad | P2 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | Fallar `GET /auth/mfa` y reintentar |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | Carga el estado |
| Automatizado en | `test/features/auth/widgets/two_step_verification_screen_test.dart` |

## CP-MOB-AUTH-059 — Acceso desde Mi perfil

| Campo | Contenido |
|---|---|
| Título | Acceso desde Mi perfil |
| Tipo / Nivel | widget |
| Prioridad | P1 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | Tocar "Verificación en dos pasos" |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | Abre la pantalla |
| Automatizado en | `test/features/profile/widgets/profile_screen_test.dart` |

## CP-MOB-AUTH-060 — `/login/mfa` sin desafío vuelve a `/login`

| Campo | Contenido |
|---|---|
| Título | `/login/mfa` sin desafío vuelve a `/login` |
| Tipo / Nivel | widget |
| Prioridad | P2 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | Navegar sin `extra` |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | Redirige |
| Automatizado en | `test/app_redirect_test.dart` |

## CP-MOB-AUTH-061 — Alta e ingreso con una app autenticadora real

| Campo | Contenido |
|---|---|
| Título | Alta e ingreso con una app autenticadora real |
| Tipo / Nivel | e2e manual (pendiente, sin ejecutar) |
| Prioridad | P0 |
| Trazabilidad | AUTH-1: MFA TOTP; `openspec/specs/auth-and-session.md`, sección Verificación en dos pasos |
| Precondiciones | Repositorios o Dio mockeados; sin backend real |
| Pasos | 1. Activar en un Android e iOS físicos. 2. Escanear el QR y usar `otpauth://`. 3. Salir e ingresar con código y con biometría. |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | El código real es aceptado y la autenticadora abre |
| Automatizado en | Manual |

## CP-MOB-AUTH-062 — Una ruta previa a la sesión identifica la app sin Authorization

| Campo | Contenido |
|---|---|
| Título | Una ruta previa a la sesión identifica la app sin Authorization |
| Tipo / Nivel | integración |
| Prioridad | P0 |
| Trazabilidad | Clientes públicos del backend (`X-Client-Id`); `openspec/specs/auth-and-session.md` |
| Precondiciones | `ApiClient` con adapter HTTP en memoria; access token guardado |
| Pasos | `POST /auth/nonce` |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | Sale con `X-Client-Id: tekoapp-mobile` y sin `Authorization` |
| Automatizado en | `test/core/api_client/api_client_credentials_test.dart` |

## CP-MOB-AUTH-063 — La renovación va sin Bearer y el reintento lo recupera

| Campo | Contenido |
|---|---|
| Título | La renovación va sin Bearer y el reintento lo recupera |
| Tipo / Nivel | integración |
| Prioridad | P0 |
| Trazabilidad | Clientes públicos del backend (`X-Client-Id`); `openspec/specs/auth-and-session.md` |
| Precondiciones | `ApiClient` con adapter HTTP en memoria; el primer `/auth/scope` responde 401 |
| Pasos | `GET /auth/scope` |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | `refresh-token` lleva `X-Client-Id` sin `Authorization`; el reintento lleva el Bearer nuevo |
| Automatizado en | `test/core/api_client/api_client_credentials_test.dart` |

## CP-MOB-AUTH-064 — Ninguna de las rutas previas a la sesión lleva Authorization

| Campo | Contenido |
|---|---|
| Título | Ninguna de las rutas previas a la sesión lleva Authorization |
| Tipo / Nivel | unitaria |
| Prioridad | P0 |
| Trazabilidad | Clientes públicos del backend (`X-Client-Id`); `openspec/specs/auth-and-session.md` |
| Precondiciones | Secure storage simulado |
| Pasos | Pasar cada ruta de `publicClientPaths` por el interceptor, con un Bearer previo |
| Datos de prueba | Datos ficticios definidos en el test |
| Resultado esperado | Se quita `Authorization`, se agrega `X-Client-Id` y no se lee el token |
| Automatizado en | `test/core/auth/bearer_auth_interceptor_test.dart` |

## Defectos asociados

| ID | Severidad | Detectado en | Descripción | Estado |
|---|---|---|---|---|
| DEF-MOB-AUTH-001 | P0 (bloquea logout y Mi perfil) | preparación de CP-MOB-AUTH-006 | `/perfil` no tenía ningún punto de entrada en la UI | Corregido: ícono `home.home.profile_button` en el AppBar de Home; cubierto por CP-MOB-AUTH-002 |
