# API de EcoPaz

Base: `http://localhost:3000` · Formato: JSON.

Respuesta correcta: `{ "ok": true, "data": ... }`
Respuesta de error: `{ "ok": false, "error": { "message": "...", "details": { "code": "..." } } }`

Todas las rutas (salvo `health`, `config`, `auth/login|register` y `/uploads`) exigen
`Authorization: Bearer <token>`. Sin ella → `401`. Con rol insuficiente → `403`.
Reglas más finas (dueño, operador asignado, zona) se validan dentro de cada servicio.

Códigos de error útiles (`error.details.code`): `OUTSIDE_LA_PAZ`, `DUPLICATE`, `TOO_FAR`.

## Sesión

| Método | Ruta | Acceso | Descripción |
|---|---|---|---|
| POST | `/api/auth/register` | público | `{name,email,password}` → `{token,user}` (siempre rol `vecino`; contraseña ≥ 8 con letras y números). |
| POST | `/api/auth/login` | público | `{email,password}` → `{token,user}`. 5 fallos seguidos → bloqueo de 5 min (`429`). |
| GET | `/api/auth/me` | auth | Usuario de la sesión. |
| GET/PATCH | `/api/profile` | auth | Perfil y estadísticas propias. |

## Reportes

| Método | Ruta | Acceso | Descripción |
|---|---|---|---|
| GET | `/api/reports` | auth | Lista (filtros: `status`, `zone`, `category`, `assigneeId`). |
| GET | `/api/reports/mine` | auth | Mis reportes. |
| POST | `/api/reports` | auth | Crea un reporte (**solo La Paz**). Si hay uno igual a <30 m → `409 DUPLICATE` (usa `confirmNew:true` para forzarlo). |
| GET | `/api/reports/:id` | dueño o personal | Detalle con historial y calificación. |
| POST | `/api/reports/:id/support` | auth | Apoya un reporte existente (sube su prioridad). |
| POST | `/api/reports/:id/claim` | operador | Toma un reporte de **sus zonas**. |
| POST | `/api/reports/:id/assign` | admin | `{operatorId, note?}` asigna o reasigna. |
| POST | `/api/reports/:id/start` | operador asignado | `asignado → en_camino`. |
| POST | `/api/reports/:id/resolve` | operador asignado | `{lat,lng,photoBase64}`; exige foto y estar a <100 m (`TOO_FAR`). → `por_confirmar`. |
| POST | `/api/reports/:id/unresolvable` | operador asignado | `{reason}` → `no_resuelto`. |
| POST | `/api/reports/:id/invalid` | operador asignado / admin | `{reason}` → `invalido`. |
| POST | `/api/reports/:id/release` | operador asignado / admin | Devuelve a la cola. |
| POST | `/api/reports/:id/review` | quien reportó | `{resolved:bool, stars:1-5, tags?, comment?}` → `cerrado` o `reabierto`. |

Estados: `pendiente, asignado, en_camino, por_confirmar, cerrado, reabierto, invalido, no_resuelto`.
Categorías: `plastico, vidrio, papel, metal, organico, escombros, otros`.
Etiquetas de calificación: `rapido, amable, profesional, tardo_mucho, no_vino, dejo_sucio, mal_trato`.

## Recolecciones

| Método | Ruta | Acceso | Descripción |
|---|---|---|---|
| GET | `/api/pickups` | auth | Vecino: las suyas · Operador: las suyas + disponibles en sus zonas · Admin: todas. |
| POST | `/api/pickups` | vecino | `{address,lat,lng,materials,notes?}` (**solo La Paz**). |
| GET | `/api/pickups/:id` | dueño o personal | Detalle con historial. |
| POST | `/api/pickups/:id/claim` | operador | `{scheduledFor:"AAAA-MM-DD"}` → `programada`. |
| POST | `/api/pickups/:id/assign` | admin | `{operatorId, scheduledFor}`. |
| POST | `/api/pickups/:id/complete` | operador asignado | `{lat,lng,photoBase64}` → `completada`. |
| POST | `/api/pickups/:id/cancel` | vecino dueño | Cancela. |
| POST | `/api/pickups/:id/release` | operador asignado / admin | Devuelve a la cola. |
| POST | `/api/pickups/:id/review` | vecino dueño | `{stars,tags?,comment?}` (solo si está `completada`). |

## Operador

| Método | Ruta | Acceso | Descripción |
|---|---|---|---|
| GET | `/api/operator/tasks` | operador | `{zones, reports:{mine,available}, pickups:{mine,available}}`. |
| GET | `/api/operator/stats` | operador | Su desempeño y calificaciones (sin nombre de quien calificó). |
| POST | `/api/ratings/:id/appeal` | operador calificado | `{text}` explica su versión. |

## Administración

| Método | Ruta | Acceso | Descripción |
|---|---|---|---|
| GET | `/api/admin/summary` | admin | Resumen general. |
| GET | `/api/admin/users` | admin | Usuarios. |
| PATCH | `/api/admin/users/:id` | admin | `{role?, active?, zones?}`. No se puede editar a uno mismo. |
| GET | `/api/admin/operators` | admin | Desempeño de cada operador. |
| GET | `/api/admin/ratings` | admin | Todas las calificaciones (con quién calificó). |
| PATCH | `/api/admin/ratings/:id` | admin | `{reviewed?, adminNote?}`. |

## Otros

| Método | Ruta | Acceso | Descripción |
|---|---|---|---|
| GET | `/api/health` | público | Estado del servidor. |
| GET | `/api/config` | público | Centro y límites de La Paz. |
| GET | `/api/containers` · `/api/containers/nearest?lat=&lng=` | auth | Contenedores. |
| GET | `/api/zones/analysis` | auth | Reportes por macrodistrito y nivel (`alta/media/baja`). Ignora los inválidos. |
| GET | `/api/recyclers` | auth | Vecino: aprobados y propios · Personal: todos (`?status=`). |
| POST | `/api/recyclers` | auth | Vecino → `pendiente`; personal → `aprobado`. |
| PATCH | `/api/recyclers/:id/status` | operador, admin | `{status: aprobado\|rechazado}`. |
| GET | `/api/notifications` · PATCH `/:id/read` · PATCH `/read-all` | auth | Privadas. Pueden traer `refType`/`refId` para abrir el detalle. |
| GET | `/api/stats/progress` | auth | `{percent, recycledKg, goalKg}`. Solo suma cuando un reporte queda **cerrado**. |
| GET | `/uploads/:archivo` | público | Fotos. |

## Variables de entorno (opcionales)

`PORT`, `MAX_RESOLVE_DISTANCE_M` (100), `AUTO_CLOSE_HOURS` (72), `ASSIGNMENT_TIMEOUT_HOURS` (48),
`DISTANCE_CHECK=off` (solo para demostraciones: desactiva la verificación de cercanía).
