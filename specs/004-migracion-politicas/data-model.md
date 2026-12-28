# Modelo propuesto · Metadatos de política

## Evolución de v1 a v2

Las ocho tablas de A conservan columnas, filas, restricciones e índices. schema_migration agrega versión 2, checksum del script, applied_at UTC y app_version. user_version pasa a 2 en el mismo commit. El esquema de Mastery comienza vacío al actualizar una biblioteca de A.

## me_policy_revision

| Columna | Tipo y regla |
| --- | --- |
| revision_id | TEXT PK, UUID canónico, identidad original inmutable |
| policy_id | TEXT NOT NULL, UUID canónico |
| policy_kind | TEXT NOT NULL no vacío, conservar el modo original |
| source_selector_version | TEXT opcional, no vacía cuando existe |
| payload_json | TEXT NOT NULL, JSON objeto válido con los parámetros originales |
| payload_schema_version | INTEGER positivo, validado en el DTO |
| source_ref | TEXT NOT NULL no vacío, referencia autorizada a la procedencia |
| recorded_at | TEXT NOT NULL, UTC fijo con microsegundos |

Índice (policy_id, recorded_at, revision_id). El DTO acepta solo el formato de payload documentado por su propietario. Un formato desconocido se conserva como metadato sin soporte y no habilita evaluación.

## me_selector_resolution

| Columna | Tipo y regla |
| --- | --- |
| policy_revision_id | TEXT PK y FK a me_policy_revision.revision_id, ON DELETE RESTRICT |
| selector_version | TEXT opcional |
| resolution_source | TEXT CHECK declared / migration_registry / missing |
| registry_entry_id | TEXT opcional |
| schema_migration_version | INTEGER FK a schema_migration.version, ON DELETE RESTRICT |

CHECK de consistencia entre campos. declared exige selector y registry_entry_id ausente. migration_registry exige selector y registry_entry_id presente. missing exige ambos ausentes. Una versión desconocida se almacena tal como fue declarada y la lectura informa unsupported. Un índice parcial de policy_revision_id WHERE selector_version IS NULL permite localizar configuración pendiente.

## Registro autorizado y conservación

En código se representan entradas tipadas con entry_id, policy_id, revision_id, policy_kind, selector_version y referencia de evidencia. Cada revision_id admite una sola correspondencia. Se valida que coincidan todas las identidades. Una duplicidad contradictoria o discrepancia con un selector explícito impide la adaptación del lote.

El lote no sustituye una revisión existente con contenido distinto. Una repetición idéntica devuelve el resultado existente. Comparar todos los datos de origen, incluidos payload, versión de formato y source_ref. recorded_at es la fecha local de primera incorporación y se conserva al reintentar. Nuevas decisiones requieren nuevas revisiones del propietario.
