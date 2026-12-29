# Tareas de QUETZIA-004-B · Despacho local

El solicitante aprobó [especificación](spec.md) y [plan](plan.md) de cfd2062 antes de implementar. Rutas de código relativas a packages/quetzia_storage. Evidencia según [guía](quickstart.md).

## Fase 1 · Preparación

- [X] T001 Confirmar #4, #3, rama, .specify/feature.json y pubspec.yaml para FR-007.

## Fase 2 · Migración común

- [X] T002 [P] Probar historial, secuencia y recibos v3 en test/migration_test.dart (FR-007, SC-005).
- [X] T003 [P] Probar cortes y WAL futuro en test/recovery_test.dart y test/recovery_probe.dart (SC-005).
- [X] T004 Crear lib/src/schema_v4.dart con claves, índices y restricciones de [data-model.md](data-model.md) para consumer_delivery.consumer, consumer_delivery.event_id, consumer_delivery.state, consumer_delivery.attempts, consumer_delivery.pending_revision_id y consumer_delivery.last_error (FR-002/004/006).
- [X] T005 Migrar v1–v3 conservando historial, copia y validación en lib/src/migrations.dart y lib/quetzia_storage.dart (FR-007).

## Fase 3 · US1 P1 · Entrega recuperable

Dos consumidores, dos reaperturas y una respuesta perdida deben dejar un efecto por destino.

- [X] T006 [P] [US1] Reproducir concurrencia, rechazo parcial, conflicto, cierre y pérdida de respuesta en test/dispatch_test.dart (SC-001/002).
- [X] T007 [P] [US1] Interrumpir efecto, marca y confirmación con test/dispatch_probe.dart (SC-001).
- [X] T008 [US1] Compartir escritor, señal tras commit y apertura en lib/quetzia_storage.dart y lib/src/command_writer.dart (FR-001).
- [X] T009 [US1] Confirmar efectos, eventos derivados y marcas por consumidor en lib/src/delivery_store.dart (FR-002).
- [X] T010 [US1] Agrupar señales y reintentar operaciones estables fuera del escritor en lib/src/dispatch.dart (FR-001/003).

## Fase 4 · US2 P1 · Orden causal

Con página de uno, observar Y1, X1 y X2 y terminar incluso ante ciclos.

- [X] T011 [US2] Probar esperas persistidas, identidades ajenas, recuperación y ciclos en test/dispatch_test.dart (SC-003).
- [X] T012 [P] [US2] Consultar dependencia exacta y persistir espera en lib/src/delivery_store.dart (FR-004).
- [X] T013 [P] [US2] Recuperar por propietario y limitar las pasadas por ventana en lib/src/dispatch.dart (FR-004/005).

## Fase 5 · US3 P2 · Compatibilidad y permisos

Revocar acceso y presentar formato futuro. Verificar aislamiento, reanudación y conservación de A.

- [X] T014 [US3] Probar denegación, formato desconocido y reanudación en test/dispatch_test.dart (SC-004/005).
- [X] T015 [P] [US3] Separar decodificación por versión en lib/src/outbox.dart (FR-005/006).
- [X] T016 [P] [US3] Revalidar ámbito, autorización y diagnóstico acotado en lib/src/delivery_store.dart (FR-006/007).

## Fase 6 · Verificación

- [X] T017 Medir historial y cadena inversa en test/dispatch_test.dart y comprobar índices (FR-005).
- [ ] T018 Verificar formato, análisis, regresión y scripts/validate.py y registrar evidencia local en evidence.md (FR-001 a FR-007).
- [ ] T019 Vincular matriz de Ubuntu y macOS y revisión independiente en evidence.md antes de cerrar #4 (SC-001 a SC-005).

## Dependencias y ejecución

Preparación → pruebas de migración → v4 → US1 como primera entrega → US2 → US3 → verificación. En cada historia reproducir primero el fallo, implementar y comprobar el resultado. Admiten trabajo paralelo los escenarios y procesos de US1, la consulta y el recorrido de US2 tras T011 y la decodificación y la autorización de US3 tras T014. Conservar las marcas de revisión de requisitos por separado.

## Phase 7: Convergence

- [X] T020 Aislar el fallo de aviso posterior a la confirmación en lib/src/command_writer.dart y probar repetición sin señal duplicada en test/dispatch_test.dart según FR-001 (partial).
- [X] T021 Revalidar autorización al salir de la cola para la llamada a otro propietario en lib/src/dispatch.dart y probar revocación en test/dispatch_test.dart según FR-006 (partial).
