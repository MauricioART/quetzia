# QUETZIA-003-B · Migración de versiones de política

**Estado** Aprobado por el solicitante en la sesión de trabajo, diseño 37190cb.
**Rama** `feat/quetzia-003-b-politicas` · **Base** `main 4ca8e7f`.
**Origen** [Issue #3](https://github.com/MauricioART/quetzia/issues/3) · [Coordinación](https://github.com/MauricioART/quetzia/issues/3#issuecomment-8154594062).

## Escenarios y pruebas de aceptación

### US1 · Actualizar una biblioteca conservando el trabajo (P1)

Como usuario puedo abrir una biblioteca creada con A después de actualizar la aplicación y recuperar mi trabajo.

1. Dada una biblioteca con el esquema de A y sus datos sintéticos, al actualizarla se conserva cada fila, identidad, revisión y valor, incluido policy_version de agenda.
2. Antes de cambiar el esquema se obtiene una copia consistente y verificable. Después del cambio, la biblioteca abre con la versión nueva.
3. Al abrir de nuevo, la actualización conserva una sola entrada por versión y los mismos datos.

### US2 · Conservar la política histórica identificada (P1)

Como responsable del aprendizaje puedo consultar qué selector corresponde a una revisión concreta sin alterar los resultados previos.

1. Dada una revisión que declara un selector, la adaptación de metadatos conserva su identificador exacto.
2. Dada una revisión sin selector que figura por identidad exacta en el registro autorizado de migración, se asocia al selector registrado conservando su procedencia.
3. Una revisión V2 anterior registrada conserva 2.0. La migración no activa 2.1 sobre esa revisión. Una política v1 conserva el selector explícito o documentado de su propia revisión.

### US3 · Informar configuración pendiente (P1)

Como consumidor de políticas recibo un resultado recuperable si falta información para elegir un selector.

1. Si faltan selector y una correspondencia exacta autorizada, se conserva la revisión y se informa configuración pendiente.
2. Una revisión no se deduce de una fecha, un nombre, un modo o la política más reciente.
3. Un selector desconocido se conserva y se informa que requiere soporte. Una contradicción entre selector declarado y registro impide la escritura del lote.
4. La ausencia de una revisión solicitada produce referencia desconocida y no crea una revisión nueva.

## Requisitos

- **FR-001.** Admitir apertura y actualización del esquema v1 realmente integrado por A. Las bibliotecas nuevas nacen en la versión actual.
- **FR-002.** Conservar todos los datos de A. El campo de agenda policy_version mantiene su significado y contenido.
- **FR-003.** Obtener copia consistente antes de migrar, con el bloqueo de biblioteca retenido. Validar historial, integridad y FKs. Confirmar esquema e historial en una transacción.
- **FR-004.** Adaptar metadatos de políticas por identidad exacta de revisión, conservar la información original y registrar el origen de la resolución.
- **FR-005.** Preservar versiones explícitas y decisiones históricas. Un cambio de 2.0 a 2.1 requiere una nueva revisión autorizada y queda fuera de la conversión automática.
- **FR-006.** Mantener ausencia, desconocimiento y conflicto como estados distintos. Los dos primeros permiten conservar el registro para consulta. Un conflicto revierte el lote.
- **FR-007.** Mantener el núcleo y los contratos independientes de SQLite. Reutilizar el adaptador y las dependencias existentes.
- **FR-008.** Probar en archivos SQLite reales con registros sintéticos y revisión, comandos y resultados registrados.

## Entidades

Biblioteca versionada, copia previa, revisión de política, resolución de selector y entrada autorizada de correspondencia por revisión. El modelo físico está en [data-model.md](data-model.md).

## Criterios de éxito

- **SC-001.** Una base real v1 actualiza a v2 y vuelve a abrir con las filas de las ocho tablas anteriores conservadas, salvo el agregado previsto al historial de esquema.
- **SC-002.** La copia previa abre como v1 y devuelve los mismos registros previos a la migración.
- **SC-003.** Los casos de selector explícito, registro exacto, ausencia, desconocido, conflicto y revisión inexistente producen los resultados del contrato.
- **SC-004.** Repetir apertura y adaptación de los mismos metadatos no crea revisiones ni resoluciones duplicadas.
- **SC-005.** La suite de A y la paridad del núcleo mantienen sus resultados, y las pruebas nuevas se ejecutan en Windows y los runners de Linux y macOS.

## Dependencias y límites

QUETZIA-002 está cerrada como completada. A fue aceptada e integrada por #63. El diseño de B se apoya en Almacenamiento y P02 §4.1 de las referencias locales del proyecto. El esquema v1 no contiene políticas Mastery. Por ello la actualización real crea su almacenamiento vacío y las correspondencias se prueban con metadatos sintéticos identificados expresamente. La aplicación de Mastery, su publicación editorial, el cálculo de suficiencia y la importación curricular completa corresponden a sus paquetes.

C conserva la recuperación guiada, la matriz de interrupciones y la verificación exhaustiva de esquemas futuros. La copia previa y el rollback transaccional son requisitos del camino de migración de B. El issue #3 permanece abierto.
