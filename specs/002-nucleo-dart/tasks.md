# Tareas · QUETZIA-002-A

**Entrada** [Especificación](spec.md), [plan](plan.md), [modelo](data-model.md), [contratos](contracts/local-ports.md) y [guía de verificación](quickstart.md).

**Coordinación** [Issue #2, sesión A y responsable MauricioART](https://github.com/MauricioART/quetzia/issues/2#issuecomment-8140429239).

**Estado** Preparación completada. La implementación empieza con la aprobación de la especificación y el plan.

## Fase 1 · Preparación

- [ ] T001 Registrar en la [lista de calidad](checklists/requirements.md) la aprobación humana de la especificación y el plan.
- [ ] T002 Crear `packages/quetzia_contracts/pubspec.yaml` y `packages/quetzia_core/pubspec.yaml` con el SDK acordado, dependencia interna unidireccional y dependencia de pruebas solo de desarrollo. Resolver y guardar `packages/quetzia_core/pubspec.lock`. FR-001, FR-006.

## Fase 2 · Contratos de consumo

- [ ] T003 [US1] Escribir primero `packages/quetzia_core/test/contracts_test.dart` con casos de identidad/revisión, resultados, paginación y reloj controlado. Registrar el fallo previo a la implementación. FR-002, FR-005.
- [ ] T004 [US1] Implementar en `packages/quetzia_contracts/lib/quetzia_contracts.dart` los identificadores y referencias de [data-model.md](data-model.md), `LocalId.value`, `ActorId.value`, `OperationId.value`, `RevisionRef.id` y `RevisionRef.revisionId`. FR-002.
- [ ] T005 [US1] Implementar en `packages/quetzia_contracts/lib/quetzia_contracts.dart` los resultados y páginas de [data-model.md](data-model.md), `Ok.value`, `Ok.warnings`, `Err.code`, `Err.message`, `Err.details`, `Page.items`, `Page.nextCursor` y `Page.truncated`. Confirmar ramas de éxito y error, avisos y página final en `contracts_test.dart`. FR-002.
- [ ] T006 [US1] Declarar en `packages/quetzia_core/lib/quetzia_core.dart` el reloj `Clock.nowUtc` de [data-model.md](data-model.md). Probar que un consumidor usa el instante sintético inyectado. FR-005.
- [ ] T007 [US1] Escribir primero en `packages/quetzia_core/test/exact_threshold_test.dart` casos por debajo, en y por encima del umbral, denominador inválido y operandos que requieran un producto exacto mayor que el rango seguro de JavaScript. Implementar en `packages/quetzia_core/lib/quetzia_core.dart` los parámetros `ExactThreshold.scaledNumerator`, `ExactThreshold.denominator` y `ExactThreshold.scaledThreshold` de [data-model.md](data-model.md). Registrar el fallo inicial y la ejecución correcta. FR-007.

## Fase 3 · Lecturas y comandos

- [ ] T008 [US2] Escribir primero `packages/quetzia_core/test/ports_test.dart` con dobles de lectura y comando. Cubrir vista actual e histórica, alcance opcional, revisión de origen, creación, actualización y presentación de los dos códigos de conflicto. FR-003, FR-004.
- [ ] T009 [US2] Implementar en `packages/quetzia_contracts/lib/quetzia_contracts.dart` la consulta y la vista de [data-model.md](data-model.md), `QueryContext.libraryId`, `QueryContext.learnerId`, `QueryContext.context`, `QueryContext.asOf`, `QueryContext.view`, `ReadSnapshot.sourceRevisions` y `ReadSnapshot.reasons`. Declarar el puerto de lectura en `packages/quetzia_core/lib/quetzia_core.dart` y comprobar que la consulta histórica de desempeño puede transportar su punto de registro en la solicitud tipada. FR-003.
- [ ] T010 [US2] Implementar en `packages/quetzia_contracts/lib/quetzia_contracts.dart` los metadatos de [data-model.md](data-model.md), `CommandMeta.libraryId`, `CommandMeta.actorId`, `CommandMeta.operationId` y `CommandMeta.expectedRevision`. Declarar en `packages/quetzia_core/lib/quetzia_core.dart` el puerto durable distinto del de lectura. Completar las comprobaciones de creación, actualización y códigos de conflicto con `ports_test.dart`. FR-004.

## Fase 4 · Verificación y entrega de A

- [ ] T011 Verificar manifiestos e imports/exports de producción de ambos paquetes. Revisar los contratos con `contract-first` y el diff Dart con `flutter-dart-code-review`. FR-001, SC-002.
- [ ] T012 Ejecutar formato, análisis, pruebas VM y Chrome y `python scripts/validate.py`. Registrar SDK, revisión, entorno, resultados y limitaciones en la evidencia de A. FR-005, FR-006, SC-003, SC-004.
- [ ] T013 Revisar el diff y confirmar en GitHub el estado, responsable y dependencia antes de preparar la entrega. Mantener QUETZIA-002 abierto para la paridad integrada y el árbol de dependencias de B.

## Orden

T001 habilita T002. Los casos de T003 y T008 preceden a la implementación de sus historias. T007 incorpora su propia secuencia TDD. La revisión y la evidencia usan los dos paquetes y la misma suite en los dos destinos.
