# Flujo de atención

El sistema **no confía ciegamente en el operador**: su trabajo lo respalda la evidencia,
lo confirma el vecino y lo supervisa el administrador.

## Reporte de basura

```
                 ┌──────────── liberar / inactividad 48 h ───────────┐
                 ▼                                                    │
 pendiente ──tomar/asignar──▶ asignado ──voy en camino──▶ en_camino ──┤
     ▲                                                               │ resolver (foto + <100 m)
     │                                                               ▼
 reabierto ◀── vecino: "NO quedó resuelto" ──────────────── por_confirmar
                                                                │  vecino: "SÍ" (o 72 h sin respuesta)
                                                                ▼
                                                             cerrado  ← el progreso global suma AQUÍ
```

Salidas laterales desde `asignado` / `en_camino`:

| Acción | Quién | Resultado |
|---|---|---|
| No pude resolverlo (motivo) | operador asignado | `no_resuelto` → el admin lo reasigna |
| Reporte inválido (motivo) | operador asignado o admin | `invalido` (no cuenta en zonas ni en el progreso) |
| Devolver a la cola | operador asignado o admin | `pendiente` / `reabierto` |

### Reglas que evitan el abuso

1. **Foto de evidencia** obligatoria al resolver.
2. **Cercanía:** el operador debe estar a menos de **100 m** del reporte (`MAX_RESOLVE_DISTANCE_M`).
3. **Confirmación del vecino:** el operador solo propone "por confirmar"; cierra el vecino.
4. **Cierre automático** a las 72 h sin respuesta (`AUTO_CLOSE_HOURS`) — queda marcado como automático.
5. **Un operador no atiende ni confirma sus propios reportes.**
6. **Zonas:** el operador solo ve y toma reportes de las zonas que el admin le asignó.
7. **Historial inalterable** de cada cambio (quién, cuándo, desde dónde).
8. **El progreso (85 %) solo suma al cerrarse**, una única vez por reporte; reabrir no lo infla.
9. **Duplicados:** si hay un reporte abierto del mismo tipo a menos de 30 m, la app propone *apoyarlo*
   (sube su prioridad) en vez de crear otro.
10. **Inactividad:** una tarea sin avances durante 48 h vuelve sola a la cola.

> Nada de esto es infalible (el GPS y las fotos se pueden falsificar). Lo que frena el abuso es la
> **combinación**: evidencia + confirmación del vecino + historial + métricas del administrador.

## Calificación del servicio

Cuando el operador marca "resuelto", el vecino responde **dos cosas separadas**:

1. **¿Quedó resuelto?** (dato objetivo) — Sí → `cerrado`; No → `reabierto` y cuenta en contra del operador.
2. **¿Cómo fue el servicio?** (opinión) — de 1 a 5 estrellas, etiquetas rápidas y comentario.
   Con 1–2 estrellas se pide un motivo.

| Rol | Qué ve |
|---|---|
| Vecino | Su propia calificación. |
| Operador | Promedio, distribución, etiquetas y comentarios **sin el nombre de quien calificó**. Puede *explicar su versión* (apelación). |
| Admin | Todo, incluido quién calificó. Promedio **junto con la cantidad** (un 5.0 con 2 votos no es confiable), tasa de reaperturas y tiempo medio. Marca calificaciones como revisadas. |

Las estrellas son una **señal para revisar**, no un castigo automático.

## Recolección

```
solicitada ──operador (elige fecha) / admin asigna──▶ programada ──completar (foto + <100 m)──▶ completada ──▶ calificación
     └── el vecino puede cancelar mientras esté solicitada o programada
```

## Recicladores

El vecino **propone** un reciclador (`pendiente`); un operador o admin lo **aprueba o rechaza**.
El directorio solo muestra aprobados, así no se publican teléfonos sin verificar.

## Roles

| | Vecino | Operador | Admin |
|---|:-:|:-:|:-:|
| Reportar basura | ✅ | ✅ (si ve basura en la calle) | — |
| Pedir recolección | ✅ | — | — |
| Mis reportes / solicitudes, confirmar y calificar | ✅ | ✅ (los suyos) | — |
| Ver cola y tomar tareas de **sus zonas** | — | ✅ | — |
| Resolver con foto + cercanía | — | ✅ | — |
| Asignar / reasignar, invalidar, devolver a la cola | — | — | ✅ |
| Aprobar recicladores | — | ✅ | ✅ |
| Usuarios, roles, zonas, activar/desactivar | — | — | ✅ |
| Operadores, calificaciones y resumen | — | su desempeño | ✅ |

## Ideas para después (no incluidas)

Sistema de sanciones graduales a vecinos con reportes falsos (aviso → límite → suspensión → bloqueo,
siempre decidido por el admin y con apelación), panel web con tablas y exportación, base de datos
real (PostgreSQL), ruta real por calles y notificaciones push.
