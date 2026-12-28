# Modelo de datos propuesto · QUETZIA-003-A

Una biblioteca pertenece a un perfil y tiene un archivo local. Al volver a abrirlo se comprueba el par de identificadores antes de entregar los repositorios. La persona que estudia puede recuperar su borrador aunque la pantalla haya perdido todos sus datos temporales.

## Diccionario de la versión inicial

Cada columna es obligatoria salvo las marcadas con `?`. Los identificadores locales y de revisión son UUID canónicos en TEXT. Los instantes se representan en UTC con seis decimales y sufijo Z. Las referencias privadas son identificadores opacos del propietario. Los campos de versión numérica son INTEGER positivos. Las demás cadenas son TEXT no vacías. Usar tablas STRICT y claves primarias explícitas.

| Tabla | Columnas y clave primaria | Restricciones y accesos |
| --- | --- | --- |
| library_scope | slot INTEGER PK, profile_id, library_id | CHECK slot = 1. Una fila al crear. Verificar ambas identidades al abrir. |
| schema_migration | version INTEGER PK, checksum, applied_at, app_version | La creación registra la versión 1 y su huella en la misma transacción que el catálogo. Reabrir conserva la fila. |
| act_attempt | attempt_id PK, learner_id, activity_revision_id, revision_id, started_at | UNIQUE revision_id. Índice (learner_id, started_at, attempt_id). La revisión de actividad es una referencia externa al conjunto de A. |
| act_attempt_draft | attempt_id PK y FK a act_attempt, revision_id, draft_version INTEGER, payload_ref, updated_at | UNIQUE revision_id. Una fila por intento abierto. Cada reemplazo cambia la revisión e incrementa la versión. |
| act_submission | attempt_id PK y FK a act_attempt, submission_id, response_ref, submitted_at | UNIQUE submission_id. La clave del intento admite un solo envío confirmado. |
| act_assessment_revision | revision_id PK, submission_id FK a act_submission.submission_id, revision_no INTEGER, decision_ref, reason, recorded_at | UNIQUE (submission_id, revision_no). La lectura toma la última revisión del envío. Conservar las anteriores. |
| tutor_consent_revision | revision_id PK, learner_id, purpose, revision_no INTEGER, granted INTEGER, recorded_at | CHECK granted IN (0, 1). UNIQUE (learner_id, purpose, revision_no). La última revisión conserva también una revocación. |
| plan_window_outcome | learner_id, goal_id, need_id, window_occurrence_id, omitted INTEGER, cause, policy_version | PK (learner_id, goal_id, need_id, window_occurrence_id). CHECK omitted IN (0, 1). Índice parcial (learner_id, goal_id, need_id) WHERE omitted = 1. |

Las FK locales usan ON DELETE RESTRICT. Los índices de claves primarias y únicas cubren las consultas por intento, envío y revisión. El ámbito de perfil está fijado por el archivo. Los identificadores de meta, necesidad, actividad y contenido privado remiten a sus propietarios. El adaptador valida su forma y el ámbito de la solicitud. Las pruebas de A emplean referencias sintéticas y comprueban la conservación de los identificadores. La recuperación del contenido privado completo depende de su repositorio propietario.

## Invariantes y transiciones

- Un intento empieza abierto. Su primer borrador tiene versión 1. Dos actualizaciones con la misma revisión esperada producen un único cambio. Una revisión obsoleta devuelve conflicto.
- Para representar un envío confirmado, una transacción retira el borrador del intento enviado, registra el envío y cambia la revisión del intento. La escritura del borrador comprueba dentro de la transacción que el intento sigue abierto. Otro intento conserva su propio borrador. Las decisiones posteriores se agregan por revisión.
- Cada ventana cuenta a lo sumo una vez por alumno, meta y necesidad. Para el ejemplo de QZ-12 se cuentan las filas omitidas de esa clave. El cómputo de turnos y de omisiones consecutivas pertenece al planificador.
- El consentimiento se conserva como hecho histórico. Reconstruir la pantalla carece de efectos sobre permisos. Una autorización efectiva depende de la comprobación del propietario.
- La caché de presentación vive en memoria por biblioteca abierta. Su clave incluye alumno y parámetros de consulta. Invalidarla tras confirmar una escritura y al cambiar de perfil. Cerrar la biblioteca libera la caché. Una lectura iniciada antes de la invalidación solo puede poblar la caché si sigue vigente la misma generación.

Este modelo delimita las relaciones necesarias para el [recorrido de aceptación](quickstart.md). El protocolo de reintentos de comandos y distribución de eventos corresponde a QUETZIA-004.
