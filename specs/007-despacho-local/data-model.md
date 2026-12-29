# Modelo de entrega local · QUETZIA-004-B

[Especificación](spec.md) · [Contrato](contracts/despacho.md) · [Esquema v3](../006-comandos-cola-local/data-model.md)

## Esquema v4 propuesto

Añadir `consumer_delivery` como tabla `STRICT` en la biblioteca. Cada fila pertenece a un único consumidor y un único evento. El ámbito se determina por el archivo, `library_scope` y la biblioteca del evento que se vuelve a verificar al escribir. La tabla nunca comparte datos entre archivos.

| Campo | Restricción y significado |
| --- | --- |
| `consumer` | TEXT obligatorio, identificador estable de la suscripción del propietario, independiente de sesión y proceso. Comparación exacta. |
| `event_id` | TEXT obligatorio, FK a `outbox.event_id` con `ON DELETE RESTRICT`. Clave primaria compuesta con `consumer`. |
| `state` | TEXT obligatorio con valores `waiting`, `pending` o `done`. |
| `attempts` | INTEGER positivo. Cuenta decisiones de entrega persistidas, incluidos aplazamientos. Un duplicado completado o un intento revertido no suma. |
| `pending_revision_id` | TEXT opcional. UUID canónico obligatorio únicamente en `waiting`. Se compara con la referencia causal del evento. |
| `last_error` | TEXT opcional limitado a códigos técnicos. Nulo al completar. Nunca texto libre, cuerpos o rutas. |

Índice por `(consumer, state, event_id)` para listar pendientes. Usar la clave primaria para comprobar duplicados. Para la búsqueda causal proponer índice de `outbox(library_id, entity_id, revision_id, event_type)` y verificar su uso con el plan de consulta. No imponer unicidad por revisión, pues una revisión puede producir distintos tipos de aviso.

## Invariantes y transiciones

| Estado observado | Decisión confirmada | Estado resultante |
| --- | --- | --- |
| Sin fila | Evento pertinente aún sin resolver | Se puede intentar tras cualquier reapertura. Nunca se infiere éxito. |
| Sin fila, `pending` o `waiting` | Falta efecto necesario | `waiting` con revisión exacta y código `predecessor_missing`. |
| Sin completar | Versión desconocida, referencia inválida, permiso retirado dentro de un ámbito válido, fallo recuperable o conflicto entre propietarios | `pending` con `unsupported_version`, `invalid_reference`, `permission_denied`, `retryable` o `operation_conflict`. Sin revisión de espera. |
| Sin completar | Efecto local confirmado o éxito comprobado del otro propietario | `done` sin error ni revisión pendiente. |
| `done` | Nueva entrega de la misma identidad | Conservar fila, contador y efecto. |

Comprobar combinaciones de estado, causa y nulabilidad con restricciones de tabla. Una espera reiterada sin cambios durante el mismo recorrido no se reescribe. No existe una reserva indefinida que pueda sobrevivir a la muerte del proceso. Ante fallo de escritura, el estado anterior sigue siendo la fuente para reintentar. Una conexión cuyo desenlace es incierto se retira antes de aceptar más trabajo.

## Actualización y recuperación

- Alta nueva con historial 1–4 en una transacción. Una v1, v2 o v3 válida se actualiza con una sola copia verificada del origen y todos los pasos pendientes bajo una única confirmación.
- Mantener el texto y checksum de los scripts 1–3. Separar la asignación histórica de versión 3 de la versión vigente. Ampliar catálogo e historial acumulados, incluidas las comprobaciones de integridad y claves externas.
- Mantener los IDs, posiciones, referencias y recibos previos y la continuidad de `sqlite_sequence`. La tabla de entregas nace vacía. Un consumidor autorizado toma los eventos de su suscripción desde la cola existente.
- Conservar la recuperación de #3. Al reabrir tras corte observar versión efectiva incluido WAL, distinguir origen íntegro y destino confirmado, preservar copias y rechazar v5 antes de habilitar el escritor.
