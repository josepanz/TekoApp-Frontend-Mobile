# CP-LOC — Ubicación exacta del profesional asignado y aviso de aproximada

Repo: Mobile (MOB). Trazabilidad general: plan maestro M8 (Tracking en vivo), commit `feat(locations): seguir la ubicación exacta del profesional asignado vía exactLocationUpdated`.
Precondición común: socket de ubicaciones y repositorio falsos (fakes/mocktail); sin red ni backend.

## CP-MOB-LOC-001 — Suscribe a la sala del profesional al montar

| Campo | Contenido |
|---|---|
| Título | Al montar el provider se suscribe a la sala con el `referenceId` del profesional |
| Tipo / Nivel | unitaria · provider |
| Prioridad | P2 |
| Trazabilidad | M8 |
| Precondiciones | Socket falso; `ProviderContainer` con overrides |
| Pasos | 1. Leer `assignedProfessionalLocationProvider(referenceId)`. 2. Revisar las suscripciones registradas. |
| Datos de prueba | `referenceId` `pro-uuid-2` |
| Resultado esperado | `subscribed == ['pro-uuid-2']` y `unsubscribed` vacío |
| Automatizado en | `test/features/locations/providers/assigned_professional_location_provider_test.dart` — `se suscribe al montar con el `referenceId` del profesional` (grupo `suscripción a la sala del profesional`) |

## CP-MOB-LOC-002 — Desuscribe al dispose

| Campo | Contenido |
|---|---|
| Título | Al cerrar la escucha del provider se desuscribe de la sala |
| Tipo / Nivel | unitaria · provider |
| Prioridad | P2 |
| Trazabilidad | M8 |
| Precondiciones | Igual que CP-MOB-LOC-001 |
| Pasos | 1. Escuchar el provider. 2. Cerrar la suscripción. 3. Revisar las desuscripciones. |
| Datos de prueba | Id `2` |
| Resultado esperado | `unsubscribed == ['pro-uuid-2']` |
| Automatizado en | `test/features/locations/providers/assigned_professional_location_provider_test.dart` — `se desuscribe al dispose` |

## CP-MOB-LOC-003 — Cambio de profesional cierra la sala anterior y abre la nueva

| Campo | Contenido |
|---|---|
| Título | Al cambiar el profesional se desuscribe del anterior y se suscribe al nuevo |
| Tipo / Nivel | unitaria · provider |
| Prioridad | P2 |
| Trazabilidad | M8 |
| Precondiciones | Dos ids de profesional |
| Pasos | 1. Montar con el primero. 2. Montar con el segundo. 3. Revisar las llamadas. |
| Datos de prueba | Dos ids definidos en el test |
| Resultado esperado | Desuscripción del anterior y suscripción del nuevo |
| Automatizado en | `test/features/locations/providers/assigned_professional_location_provider_test.dart` — `al cambiar de profesional se cierra el anterior y abre el nuevo` |

## CP-MOB-LOC-004 — Aplica exactLocationUpdated del asignado e ignora otros

| Campo | Contenido |
|---|---|
| Título | Aplica la ubicación exacta del profesional asignado e ignora la de otro profesional |
| Tipo / Nivel | unitaria · provider |
| Prioridad | P1 |
| Trazabilidad | M8 |
| Precondiciones | Stream `exactLocationUpdated` controlable |
| Pasos | 1. Emitir evento del asignado y verificar el estado. 2. Emitir evento de otro profesional y verificar que no cambia. |
| Datos de prueba | Coordenadas del test |
| Resultado esperado | Estado actualizado solo con el asignado |
| Automatizado en | `test/features/locations/providers/assigned_professional_location_provider_test.dart` — `se actualiza con exactLocationUpdated del profesional asignado` y `ignora eventos exactos de otro profesional` |

## CP-MOB-LOC-005 — Fallback a aproximada ante subscriptionError

| Campo | Contenido |
|---|---|
| Título | Ante `subscriptionError` del profesional asignado cae a la posición aproximada; el error de otro profesional no activa el fallback |
| Tipo / Nivel | unitaria · provider |
| Prioridad | P1 |
| Trazabilidad | M8; degradación controlada |
| Precondiciones | Stream `subscriptionError` controlable; repositorio con última ubicación conocida |
| Pasos | 1. Emitir `subscriptionError` del asignado y verificar el fallback. 2. Repetir con otro profesional. |
| Datos de prueba | `referenceId` (UUID) del test |
| Resultado esperado | Fallback activo solo para el asignado (comparación por `referenceId`) |
| Automatizado en | `test/features/locations/providers/assigned_professional_location_provider_test.dart` — `ante subscriptionError cae a la posición aproximada` y `un subscriptionError de otro profesional no activa el fallback` |

## CP-MOB-LOC-006 — Servicio socket suscribe antes de conectar y re-suscribe al reconectar

| Campo | Contenido |
|---|---|
| Título | Suscribir antes de conectar emite al conectarse; tras reconectar re-suscribe; unsubscribe retira la sala de las re-suscripciones |
| Tipo / Nivel | unitaria · servicio |
| Prioridad | P1 |
| Trazabilidad | M8 (WS subscribe/unsubscribe); M-03 |
| Precondiciones | Socket.IO falso en el test |
| Pasos | 1. Suscribir y luego conectar. 2. Simular reconexión. 3. Desuscribir y reconectar. |
| Datos de prueba | `referenceId` (UUID) del profesional: `subscribeToProfessional`/`unsubscribeFromProfessional` mandan `{ professionalReferenceId: "<UUID>" }` |
| Resultado esperado | Emisión al conectar, re-emisión al reconectar, ninguna tras unsubscribe |
| Automatizado en | `test/core/realtime/locations_socket_service_test.dart` — `suscribir antes de conectar emite al conectarse`, `re-suscribe tras reconectar` y `unsubscribe saca al profesional de las re-suscripciones` (grupo `SocketIoLocationsSocketService — salas de ubicación exacta`) |

## CP-MOB-LOC-007 — Servicio expone exactLocationUpdated y subscriptionError como streams

| Campo | Contenido |
|---|---|
| Título | El servicio expone ambos eventos como streams |
| Tipo / Nivel | unitaria · servicio |
| Prioridad | P2 |
| Trazabilidad | M8 |
| Precondiciones | Igual que CP-MOB-LOC-006 |
| Pasos | 1. Emitir cada evento desde el socket falso. 2. Escuchar el stream correspondiente. |
| Datos de prueba | Payloads del test: `exactLocationUpdated` y `subscriptionError` con `professionalReferenceId` |
| Resultado esperado | Cada evento llega por su stream; `professionalReferenceId` es String |
| Automatizado en | `test/core/realtime/locations_socket_service_test.dart` — `expone exactLocationUpdated y subscriptionError como streams` |

## CP-MOB-LOC-008 — El mapa muestra el aviso de ubicación aproximada

| Campo | Contenido |
|---|---|
| Título | El mapa de profesionales cercanos muestra "Ubicación aproximada · solo profesionales en línea" |
| Tipo / Nivel | funcional · widget |
| Prioridad | P2 |
| Trazabilidad | M8; privacidad (la ubicación de cercanos es aproximada) |
| Precondiciones | `mapCenterProvider` y controller de cercanos sobreescritos; locale `es` |
| Pasos | 1. Montar `NearbyProfessionalsMapScreen`. 2. Buscar la key del aviso y el texto. |
| Datos de prueba | Centro -25.3, -57.6; un profesional fixture |
| Resultado esperado | Aviso presente (key `nearby_professionals_approximate_notice`) con el texto exacto |
| Automatizado en | `test/features/locations/widgets/nearby_professionals_map_screen_test.dart` — `muestra el aviso de ubicación aproximada sobre el mapa` |

## CP-MOB-TRK-001 — Aviso de ubicación aproximada en el detalle del servicio (W4)

| Campo | Contenido |
|---|---|
| Título | Si la posición viene del canal global aproximado se avisa al usuario |
| Tipo / Nivel | widget |
| Prioridad | P1 |
| Trazabilidad | M8; DEF-MOB-005 |
| Precondiciones | `assignedProfessionalLocationProvider(referenceId)` sobreescrito con `isApproximate: true` |
| Pasos | 1. Abrir el detalle de un servicio IN_PROGRESS. 2. Revisar la sección de tracking. |
| Datos de prueba | Posición -25.29, -57.62 |
| Resultado esperado | Mapa visible y texto "Ubicación aproximada: el seguimiento exacto no está disponible en este momento" |
| Automatizado en | `test/features/services/widgets/service_detail_screen_test.dart` — `avisa que la ubicación es aproximada cuando cae al canal global`; el provider marca `isApproximate` en `assigned_professional_location_provider_test.dart` (`ante subscriptionError cae a la posición aproximada`) |

## CP-MOB-TRK-002 — Sin aviso con posición exacta

| Campo | Contenido |
|---|---|
| Título | Con la posición exacta no aparece el aviso de aproximada |
| Tipo / Nivel | widget |
| Prioridad | P1 |
| Trazabilidad | M8; DEF-MOB-005 |
| Precondiciones | Igual, con `isApproximate: false` |
| Pasos | Igual que CP-MOB-TRK-001 |
| Datos de prueba | Posición -25.29, -57.62 |
| Resultado esperado | Mapa visible, sin el aviso |
| Automatizado en | `service_detail_screen_test.dart` — `no muestra el aviso de aproximada con la posición exacta` |

## CP-MOB-TRK-010 / 011 — Flujos Maestro de tracking en vivo (escritos, sin ejecutar)

| Campo | Contenido |
|---|---|
| Título | El profesional se pone en línea (010) y el cliente ve el mapa en vivo (011) |
| Tipo / Nivel | e2e Maestro, dos emuladores |
| Prioridad | P2 |
| Trazabilidad | M8 |
| Precondiciones | Servicio IN_PROGRESS de cliente_a con pro_aprobado; GPS del emulador del profesional con `adb emu geo fix <lon> <lat>` (el orden es longitud, latitud) |
| Pasos | Ver los comentarios de cada flujo |
| Resultado esperado | `services.detail.tracking_map` visible y el marcador se desplaza al mover el GPS |
| Automatizado en | `.maestro/m8-tracking-profesional-emite.yaml`, `.maestro/m8-tracking-cliente-ve.yaml` (sin ejecutar: no hay emulador) |

## CP-MOB-LOC-009 — `connect_error: unauthorized` del socket de ubicaciones

| Campo | Contenido |
|---|---|
| Título | Un token inválido rechazado por el middleware del gateway (`connect_error` con mensaje `unauthorized`) se maneja: con token renovado se reconecta; con el mismo token se pasa a `error` y se corta sin esperar los reintentos |
| Tipo / Nivel | unitaria · servicio |
| Prioridad | P1 |
| Trazabilidad | BE PR #64 (handshake autenticado por middleware); M-03 |
| Precondiciones | Socket.IO falso y `tokenReader` controlable |
| Pasos | 1. Emitir `connect_error` `unauthorized` con el mismo token. 2. Repetir con un token distinto en el storage. Sin cambio pero con refresh disponible, se renueva antes de rendirse (CP-MOB-LOC-010). 3. Emitir un `connect_error` que no es `unauthorized`. |
| Datos de prueba | Mensaje como `String` y como objeto `{message}` |
| Resultado esperado | 1. `error` + `disconnected`. 2. `reconnecting` y se reintenta. 3. Sigue el conteo normal de reintentos |
| Automatizado en | `test/core/realtime/locations_socket_service_test.dart` — grupo `SocketIoLocationsSocketService — connect_error unauthorized` |

## CP-MOB-LOC-010 — Renueva la sesión del socket y reconecta

| Campo | Contenido |
|---|---|
| Título | Renueva la sesión del socket y reconecta |
| Tipo / Nivel | unitaria · servicio |
| Prioridad | P1 |
| Trazabilidad | M8; `openspec/specs/realtime-location.md` |
| Precondiciones | Socket.IO falso, refresher y reloj inyectados |
| Pasos | 1. Emitir `sessionExpired` o `disconnect` iniciado por el servidor. 2. Repetir con el refresh fallando y con desconexiones seguidas. |
| Datos de prueba | Payloads del test |
| Resultado esperado | Un solo refresh por vencimiento y reconexión; si falla o se supera el tope, `error` + `disconnected`; una caída de red no refresca |
| Automatizado en | `test/core/realtime/locations_socket_service_test.dart` — grupo `SocketIoLocationsSocketService — sesión vencida y reconexión` |

## CP-MOB-LOC-011 — Respeta retryAfterMs ante THROTTLED

| Campo | Contenido |
|---|---|
| Título | Respeta retryAfterMs ante THROTTLED |
| Tipo / Nivel | unitaria · servicio |
| Prioridad | P2 |
| Trazabilidad | M8; `openspec/specs/realtime-location.md` |
| Precondiciones | Socket.IO falso, refresher y reloj inyectados |
| Pasos | 1. Emitir `locationUpdateError`. 2. Enviar ubicación antes y después de la ventana. |
| Datos de prueba | Payloads del test |
| Resultado esperado | No se envía antes de `retryAfterMs`; otro código no frena; sin conexión queda solo la última |
| Automatizado en | `test/core/realtime/locations_socket_service_test.dart` — `con THROTTLED no envía hasta que pase retryAfterMs`, `otro código de error no frena el envío`, `sin conexión solo conserva la última posición` |

## CP-MOB-LOC-012 — Trata subscriptionRevoked como rechazo

| Campo | Contenido |
|---|---|
| Título | Trata subscriptionRevoked como rechazo |
| Tipo / Nivel | unitaria · servicio |
| Prioridad | P1 |
| Trazabilidad | M8; `openspec/specs/realtime-location.md` |
| Precondiciones | Socket.IO falso, refresher y reloj inyectados |
| Pasos | 1. Suscribir. 2. Emitir `subscriptionRevoked`. 3. Reconectar. |
| Datos de prueba | Payloads del test |
| Resultado esperado | Llega por `subscriptionErrors` y no se vuelve a suscribir |
| Automatizado en | `test/core/realtime/locations_socket_service_test.dart` — `subscriptionRevoked avisa y no vuelve a suscribir` |

## CP-MOB-LOC-013 — Envía la última posición al vencer la ventana THROTTLED

| Campo | Contenido |
|---|---|
| Título | La posición descartada o rechazada se envía una sola vez al vencer `retryAfterMs` |
| Tipo / Nivel | unitaria · servicio |
| Prioridad | P2 |
| Trazabilidad | M8; `openspec/specs/realtime-location.md` |
| Precondiciones | Socket.IO falso, reloj y temporizador simulados |
| Pasos | 1. Emitir `THROTTLED`. 2. Enviar posiciones. 3. Avanzar el tiempo. 4. Repetir con `disconnect`. |
| Datos de prueba | `retryAfterMs: 2000` |
| Resultado esperado | Un solo envío con la última posición; ninguno si llegó una más nueva o se desconectó |
| Automatizado en | `test/core/realtime/locations_socket_service_test.dart` — `al vencer la ventana envía una sola vez la última descartada` y siguientes |

## CP-MOB-LOC-014 — Los eventos sobreviven a la recreación del socket sin duplicarse

| Campo | Contenido |
|---|---|
| Título | Los streams siguen entregando tras recrear el socket y cada provider cancela al descartarse |
| Tipo / Nivel | unitaria · servicio y provider |
| Prioridad | P1 |
| Trazabilidad | M8; M-03 |
| Precondiciones | Socket.IO falso |
| Pasos | 1. Escuchar los streams. 2. Adoptar un socket nuevo y emitir eventos. 3. Descartar el provider. |
| Datos de prueba | Payloads del test |
| Resultado esperado | Una entrega por evento; sin oyentes tras el descarte |
| Automatizado en | `locations_socket_service_test.dart` — `los streams siguen entregando tras recrear el socket, sin duplicar`; `nearby_professionals_provider_test.dart` — `deja de escuchar al descartarse y no duplica al recargar`; `assigned_professional_location_provider_test.dart` — `se desuscribe al dispose` |

## CP-MOB-LOC-015 — Latido de ubicación del profesional en línea

| Campo | Contenido |
|---|---|
| Título | Reenvía la última posición cada 60 s sin envíos |
| Tipo / Nivel | unitaria · servicio |
| Prioridad | P1 |
| Trazabilidad | M8; `openspec/specs/realtime-location.md` |
| Precondiciones | Socket falso (mocktail), temporizador simulado |
| Pasos | 1. Enviar una posición. 2. Avanzar el tiempo. 3. Repetir sin conexión, en ventana `THROTTLED`, sin posición y tras `disconnect`. |
| Datos de prueba | Intervalo 60 s; `retryAfterMs: 90000` |
| Resultado esperado | Un reenvío por intervalo solo con posición, conexión y fuera de la ventana; ninguno tras desconectar |
| Automatizado en | `test/core/realtime/locations_socket_service_test.dart` — grupo `latido de ubicación` |

## CP-MOB-LOC-016 — Arranca la emisión si el perfil ya está en línea

| Campo | Contenido |
|---|---|
| Título | Arranca la emisión si el perfil ya está en línea |
| Tipo / Nivel | unitaria · provider y widget |
| Prioridad | P1 |
| Trazabilidad | M8; `openspec/specs/realtime-location.md` |
| Precondiciones | Socket, permiso y stream de posición falsos |
| Pasos | 1. Abrir con el perfil en línea. 2. Tocar el switch. 3. Apagar durante el arranque. |
| Datos de prueba | Perfil fixture con `isOnline: true` |
| Resultado esperado | Una sola conexión; apagar durante el arranque no deja la emisión prendida |
| Automatizado en | `test/features/locations/providers/online_status_controller_provider_test.dart` — grupo `emisión al arrancar en línea y corte del socket` |

## CP-MOB-LOC-017 — Avisa que no se está emitiendo y permite reintentar

| Campo | Contenido |
|---|---|
| Título | Avisa que no se está emitiendo y permite reintentar |
| Tipo / Nivel | unitaria · provider y widget |
| Prioridad | P1 |
| Trazabilidad | M8; `openspec/specs/realtime-location.md` |
| Precondiciones | Socket, permiso y stream de posición falsos |
| Pasos | 1. Negar el permiso o emitir `error` del socket. 2. Reintentar. 3. Pasar a offline. |
| Datos de prueba | Perfil fixture con `isOnline: true` |
| Resultado esperado | Aviso y botón Reintentar; sin PATCH a offline; reintentar reconecta; offline limpia el aviso |
| Automatizado en | `test/features/locations/providers/online_status_controller_provider_test.dart` y `professional_home_screen_test.dart` — `en línea sin poder emitir lo avisa y ofrece reintentar` |
