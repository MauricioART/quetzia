# Contrato local propuesto · QUETZIA-003-A

El adaptador de escritorio utiliza los [puertos de QUETZIA-002](../../002-nucleo-dart/contracts/local-ports.md). El consumidor opera con identificadores y resultados tipados. El adaptador conserva las conexiones y las rutas.

## Apertura y cierre

El registro local entrega el perfil, la biblioteca autorizada y su directorio canónico. Abrir una biblioteca nueva exige una solicitud explícita de creación. Una reapertura de archivo ausente devuelve `STORAGE_ERROR`. Un ámbito distinto devuelve `INCOMPATIBLE_CONTEXT` antes de servir datos.

Un coordinador por proceso reserva la ruta canónica antes de iniciar la apertura asíncrona. Mantiene un bloqueo exclusivo del sistema sobre un archivo auxiliar de la biblioteca mientras está abierta. Una segunda instancia que compite por el bloqueo recibe un fallo recuperable. La existencia del archivo auxiliar por sí sola carece de valor como bloqueo. Un fallo de apertura libera la reserva, las conexiones y el bloqueo adquirido. Al cerrar, dejar de aceptar operaciones, terminar la cola, cerrar conexiones y liberar el bloqueo en ese orden.

## Operaciones

| Operación | Entrada | Resultado esperado |
| --- | --- | --- |
| Consultar estado actual mediante ReadPort | QueryContext con biblioteca, alumno, perfil y vista actual. La solicitud contiene los dos intentos, propósito del consentimiento, meta y necesidad. | ReadSnapshot con identificación del envío y decisión más reciente, borrador y versión del otro intento, última decisión de consentimiento y total de omisiones. Una ausencia se expresa como valor opcional. El total comienza en cero. |
| Crear borrador mediante DurableCommandPort | CreateCommandMeta, intento y referencia privada de contenido | Revisión nueva, versión 1 e instante del reloj UTC inyectado. Rechazar intento inexistente, enviado o con borrador previo. |
| Actualizar borrador mediante DurableCommandPort | UpdateCommandMeta con revisión esperada del borrador, intento y referencia privada | Revisión nueva, versión siguiente e instante UTC. Comparar y escribir dentro de la misma transacción. |
| Descartar vista | Biblioteca abierta | Invalidar la caché en memoria. La siguiente consulta reconstruye el estado mediante una lectura consistente. |

Usar `LibraryId`, `LearnerId`, `EntityId` y `RevisionId` del paquete de contratos. Las lecturas comprueban el contexto y devuelven las revisiones de origen disponibles. La consulta de A admite la vista actual. Rechazar una vista histórica con `INCOMPATIBLE_CONTEXT`. Comprobar el ámbito y el actor autorizado antes de acceder a registros o caché. Las pruebas preparan los hechos confirmados con datos sintéticos mediante una utilidad interna de prueba. La API de producto de A se limita a las operaciones anteriores.

## Concurrencia y fallos

Un solo trabajador procesa la cola de escrituras de una biblioteca. Cada operación usa una transacción corta. Activar y leer de vuelta foreign_keys=ON en cada conexión, journal_mode=WAL en el archivo y synchronous=FULL en el escritor. La conexión de lectura usa query_only=ON y una transacción por vista. La espera propuesta ante SQLITE_BUSY es de 1 segundo por adquisición, configurable para pruebas. Al agotar la espera, revertir cualquier transacción activa y devolver el control al llamador.

| Situación | Código de Err |
| --- | --- |
| Actor sin permiso | PERMISSION_DENIED |
| Referencia inexistente dentro del ámbito | UNKNOWN_REFERENCE |
| Borrador ya creado o intento enviado | INVALID_STATE |
| Revisión esperada obsoleta | REVISION_CONFLICT |
| Bloqueo de otra instancia o contención agotada | STORAGE_ERROR con motivo estable y retryable=true |
| Error de almacenamiento distinto | STORAGE_ERROR con motivo acotado |

El llamador conserva la solicitud y sus metadatos para un reintento explícito. Evitar incluir contenido privado o rutas en diagnósticos. La garantía de recuperación de un resultado ya confirmado mediante clave de operación se prueba en QUETZIA-004.
