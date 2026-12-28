# Tareas de QUETZIA-004-A · Confirmación y cola

Especificación y plan de `6e3c599` aprobados por el solicitante. [Coordinación](https://github.com/MauricioART/quetzia/issues/4#issuecomment-8163643076). Rutas relativas a `packages/quetzia_storage` salvo donde se indique.

## Preparación

- [X] T001 Verificar #3, rama, aprobación y línea base de [quickstart.md](quickstart.md).

## Fundamentos

- [X] T002 Probar el vector compartido de FR-002 en `../quetzia_core/test/command_encoding_test.dart` y añadir el codificador puro de `../quetzia_core/lib/src/command_encoding.dart`.

## US3 · Compatibilidad previa a las escrituras

- [X] T003 [US3] Probar FR-006 y SC-004 desde v1/v2, doble apertura, v4 y cortes en `test/migration_test.dart` y `test/recovery_test.dart`.
- [X] T004 [US3] Migrar en `lib/src/migrations.dart` y `lib/quetzia_storage.dart`. Crear `lib/src/schema_v3.dart` según [data-model.md](data-model.md) para command_result.library_id, command_result.actor_id, command_result.operation_id, command_result.command_type, command_result.command_version, command_result.payload_hash, command_result.result_version, command_result.result_json, command_result.committed_at, outbox.seq, outbox.event_id, outbox.library_id, outbox.actor_id, outbox.operation_id, outbox.event_type, outbox.schema_version, outbox.entity_id, outbox.revision_id, outbox.recorded_at y outbox.refs_json.

## US1 · Recuperar el resultado original

- [X] T005 [US1] Probar permisos, conflictos, repetición concurrente e histórica en `test/commands_test.dart` y `test/policy_metadata_test.dart` (FR-001 a FR-003, SC-001 y SC-002).
- [X] T006 [US1] Integrar escritor y códecs en `lib/src/command_writer.dart`, `lib/quetzia_storage.dart` y `lib/src/policy_repository.dart` según [contrato](contracts/comandos.md). Verificar R1 tras R2.

## US2 · Recuperar eventos sin consumirlos

- [X] T007 [US2] Forzar rechazos, fallos parciales, páginas y terminaciones de proceso con 0, 1 y 2 eventos en `test/outbox_test.dart` y `test/command_probe.dart` (FR-004/005, SC-003).
- [X] T008 [US2] Confirmar eventos en `lib/src/command_writer.dart` y paginar en `lib/src/outbox.dart`. Comprobar IDs y posiciones en dos reaperturas.

## Verificación

- [X] T009 Repetir la matriz local y registrar resultados en [evidence.md](evidence.md). Revisar contratos y diferencias respecto a main.
- [X] T010 Registrar matriz Storage de Linux y macOS en [evidence.md](evidence.md) tras publicar el PR.

## Orden

T001 → T002 → T003–T004 → T005–T006 → T007–T008 → T009 → T010. La migración de US3 habilita el primer incremento útil de US1. Se pueden preparar en paralelo los datos v2 y los vectores puros, los casos de ambos puertos y los escenarios de páginas y cortes. Cada prueba precede a su implementación. B conserva despacho y predecesoras.
