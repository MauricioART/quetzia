# Contrato propuesto de adaptación de políticas

El paquete de almacenamiento exporta tipos Dart, compatibles con los IDs y Result existentes. No se agrega un servicio HTTP.

## Entrada del propietario

PolicyMetadata contiene policyId, revisionId, kind, selectorVersion opcional, payload objeto JSON, payloadSchemaVersion positivo y sourceRef. La operación por lote usa el ámbito de la biblioteca abierta y actor autorizado de A. El propietario entrega revisiones verificadas. Este contrato conserva metadatos y resuelve versiones. El importador curricular completo y la publicación de políticas tendrán sus propias verificaciones.

Adaptar un lote valida tamaño y tipos antes de iniciar. Propuesta inicial de límites de 1000 revisiones por lote y 1 MiB por payload. Cada revisión se guarda con una resolución en la misma transacción, o se revierte el lote completo. Las pruebas verifican ambos límites. La lista de correspondencias autorizadas pertenece al adaptador y no puede suministrarla un consumidor de producto.

El tamaño del payload se mide en bytes UTF-8 tras serializarlo. La API de B recibe mapas tipados con claves únicas y rechaza valores no JSON y números no finitos. El decodificador de una futura importación debe rechazar claves duplicadas antes de construir esos mapas. Comparar payloads como objetos JSON con claves ordenadas de forma canónica para que el orden de claves no cambie el resultado de un reintento. La repetición devuelve la resolución guardada. Completar posteriormente una correspondencia pendiente requiere otra migración autorizada con registro de procedencia.

## Consulta por revisión

Una lectura mediante ReadPort con biblioteca y contexto autorizado recibe RevisionId y devuelve ReadSnapshot de PolicyResolution con revisión, selector original, selector resuelto, procedencia y estado.

| Condición | Resultado |
| --- | --- |
| Selector declarado o correspondencia exacta y soportada | Ok con estado resolved |
| Revisión conservada sin selector ni correspondencia | Ok con estado configuration_pending |
| Versión de selector o formato desconocida | Ok con estado unsupported, conservando valores originales |
| Revisión inexistente | Err UNKNOWN_REFERENCE |
| Entrada inválida o lote excedido | Err INVALID_INPUT |
| Registro contradictorio o reintento con contenido distinto | Err REVISION_CONFLICT, lote revertido |
| Actor o biblioteca incompatibles | Err PERMISSION_DENIED o INCOMPATIBLE_CONTEXT |
| Error de copia o almacenamiento | Err STORAGE_ERROR, con motivo acotado y referencia de copia cuando exista |

El resultado de consulta permite explicar el estado. Un consumidor que pida habilitar evaluación debe convertir configuration_pending y unsupported en POLICY_BLOCKED con motivo estable. El adaptador de B no evalúa aprendizaje.

Las correspondencias iniciales de producción están vacías. Para probar 2.0 se inyecta internamente una entrada sintética por identidad exacta. La creación de nuevas revisiones ADAPTIVE_V2 con selector 2.1 corresponde al propietario editorial y se comprueba aquí mediante metadatos de prueba explícitos.

La lectura reconoce los identificadores 2.0 y 2.1 como versiones documentadas de ADAPTIVE_V2. Esto identifica una política sin afirmar que el motor de cálculo esté implementado. Los identificadores de modalidades v1 se conservan tal como constan en los metadatos. Cualquier identificador sin contrato conocido devuelve unsupported.

## Apertura

La apertura conserva la firma pública de A o añade un dato opcional compatible para informar la copia creada. Los errores no exponen datos de alumnos ni rutas absolutas. El diagnóstico identifica la copia por nombre relativo y biblioteca autorizada. El directorio de copia permanece bajo el ámbito de la biblioteca.
