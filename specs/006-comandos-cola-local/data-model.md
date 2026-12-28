# Modelo persistente propuesto · QUETZIA-004-A

[Plan](plan.md) · [Contrato](contracts/comandos.md) · [FR-001 a FR-006](spec.md)

## Esquema v3

Dos tablas `STRICT` nuevas en el mismo archivo de la biblioteca. Todos los campos son obligatorios salvo los indicados. Texto identificador no vacío, comparación binaria, parámetros enlazados. La biblioteca y el perfil se comprueban contra la única fila de `library_scope` al abrir y al construir el contexto del escritor. No se presupone una clave única sobre `library_scope.library_id`.

### command_result · una fila por operación confirmada

| Campo | Tipo y regla |
| --- | --- |
| `library_id`, `actor_id`, `operation_id` | TEXT, clave primaria compuesta en este orden. Biblioteca UUID canónico y los otros dos valores opacos. |
| `command_type`, `command_version` | TEXT e INTEGER positivo. Seleccionan el contrato original. No amplían la clave. |
| `payload_hash` | BLOB de 32 bytes, SHA-256 del sobre canónico. |
| `result_version`, `result_json` | INTEGER positivo y TEXT objeto JSON válido. Validar al escribir y leer con el códec de tipo y versión. |
| `committed_at` | TEXT UTC con seis decimales. Instante del reloj inyectado que se conserva al confirmar. |

El registro pasa directamente de ausente a confirmado. No se persiste una reserva. Nunca se reemplaza un recibo por el resultado de una repetición. El códec v1 incluye avisos de `Ok.warnings` en orden y los siguientes valores mínimos.

| Comando | Representación y recuperación |
| --- | --- |
| `draft.save` | ID de intento, revisión generada, versión positiva del borrador y fecha original. Tomar la referencia opaca del cuerpo idéntico ya autorizado y verificado. No leer el borrador actual ni duplicar su contenido. |
| `policy.adapt` | Lista ordenada de IDs de revisión, incluidas repeticiones. Rehidratar las filas inmutables de política y resolución por ID en la misma transacción. Cotejar cantidad, orden y procedencia con la instantánea normalizada. Preservar fecha, fuente, entrada de registro y selector incluso si faltaba. Nunca resolver de nuevo. |

Si falta una fila, un campo requerido o el lector de versión, bloquear la repetición con `STORAGE_ERROR`. Conservar el recibo para diagnóstico. El esquema de metadatos v2 sigue siendo la fuente de cada valor histórico. Una futura modificación de esas filas requiere migrar o versionar antes los recibos afectados.

### outbox · cero o más eventos por recibo

| Campo | Tipo y regla |
| --- | --- |
| `seq` | INTEGER PRIMARY KEY AUTOINCREMENT. Orden local creciente, admite huecos. La clave ya da acceso por rango. |
| `event_id` | TEXT UNIQUE, UUID canónico generado por el propietario dentro del flujo de confirmación. |
| `library_id`, `actor_id`, `operation_id` | TEXT, FK compuesta hacia `command_result` con borrado restringido. Índice por los tres campos y `seq` para comprobar el conjunto de una operación. |
| `event_type`, `schema_version` | TEXT identificador de evento e INTEGER positivo. |
| `entity_id`, `revision_id` | TEXT identificadores de la entidad y revisión del propietario. |
| `recorded_at` | TEXT UTC con seis decimales, del mismo reloj. El orden se determina por `seq`. |
| `refs_json` | TEXT objeto JSON validado contra lista de claves permitidas de cada tipo. Vacío si no aplica. Solo IDs necesarios, incluidos perfil o revisión causal cuando proceda. |

La existencia de la fila permite consultar el evento. Una lectura no lo marca ni lo elimina. La proyección interna omite actor, operación, huella y recibo. Un ID de evento repetido durante una operación nueva invalida todo el cambio. No usar inserciones que ignoren conflictos.

**Frontera con B.** La lectura por posición identifica eventos disponibles. Un consumidor puede tener pendientes anteriores a esa posición. B registrará por separado el estado por consumidor y evento, intentos, causa y predecesora, incluido el esquema desconocido. A no adelanta marcas ni purga el historial.

## Alta y actualización

| Origen observado en lectura y revalidado bajo bloqueo | Acción |
| --- | --- |
| Biblioteca nueva solicitada | Crear v1, v2 y v3 con historial en una transacción. Sin copia previa. |
| v1 válida | Copia verificable de v1 y una transacción con etapas 2 y 3. Un corte intermedio conserva v1. |
| v2 válida | Copia verificable de v2 y una transacción con etapa 3. Conservar políticas y selectores. |
| v3 válida | Abrir sin migrar ni crear copias. |
| Versión futura, catálogo incoherente o ámbito distinto | Aplicar los [diagnósticos de apertura](../005-recuperacion-biblioteca/contracts/apertura.md) y preservar los archivos. |

Conservar los textos SQL históricos y sus sumas. Registrar cada etapa con su versión, suma, fecha y versión de aplicación. Verificar el catálogo acumulado, la integridad, el ámbito y las claves externas de origen, copia y destino. Ambas tablas nacen vacías. No inferir operaciones a partir de hechos anteriores. Ante desenlace incierto, volver a inspeccionar incluyendo WAL antes de decidir. No restaurar una copia automáticamente.
