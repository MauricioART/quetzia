# Modelo de valores · QUETZIA-002-A

| Campo | Restricción observable |
| --- | --- |
| `LocalId.value` | Cadena de UUID local para identidades de dominio, con tipos de biblioteca, aprendiz, entidad y revisión diferenciables en la API. |
| `ActorId.value` | Identificador tipado y opaco de actor. Puede representar actores internos conforme a Interacciones §2. |
| `OperationId.value` | Identificador tipado y opaco de operación dentro de una biblioteca y actor. |
| `RevisionRef.id` | Identidad tipada de la entidad referenciada. |
| `RevisionRef.revisionId` | Identidad exacta de la revisión de la entidad. |
| `QueryContext.libraryId` | Biblioteca requerida. |
| `QueryContext.learnerId` | Perfil opcional, requerido por el puerto cuando la operación sea de perfil. |
| `QueryContext.context` | Valor de contexto tipado por el consumidor y explícito en la consulta. |
| `QueryContext.asOf` | Instante de referencia requerido, representado en UTC. |
| `QueryContext.view` | Vista actual o histórica. El puerto histórico de desempeño incorpora además el punto de registro en su solicitud específica. |
| `ReadSnapshot.sourceRevisions` | Referencias exactas que sustentan la vista cuando correspondan. |
| `ReadSnapshot.reasons` | Razones de dominio que sustentan la decisión cuando correspondan. |
| `CommandMeta.libraryId`, `CommandMeta.actorId`, `CommandMeta.operationId` | Campos requeridos. Juntos identifican la operación durable. |
| `CommandMeta.expectedRevision` | Requerida al actualizar un recurso existente. Ausente al crearlo. |
| `Ok.value`, `Ok.warnings` | Valor tipado y avisos, que pueden estar vacíos. |
| `Err.code`, `Err.message`, `Err.details` | Código estable, mensaje y detalles de dominio cuando existan. El conflicto de revisión y el de idempotencia tienen códigos distintos. |
| `Page.items`, `Page.nextCursor`, `Page.truncated` | Elementos, cursor opcional y marca de truncamiento explícita. El cursor pertenece a la consulta y revisión de origen. |
| `Clock.nowUtc` | Instante UTC obtenido de una dependencia inyectada. |
| `ExactThreshold.scaledNumerator`, `ExactThreshold.denominator`, `ExactThreshold.scaledThreshold` | Magnitudes enteras exactas. Denominador positivo. Numerador y umbral usan la escala de un millón según Mastery §5. La igualdad satisface el umbral. |
