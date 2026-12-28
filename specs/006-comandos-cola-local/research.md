# Decisiones de diseño · QUETZIA-004-A

## Evidencia de partida

El 28 de diciembre de 2026 se actualizó la caché con `scripts/sync_issues.py` y se consultó `scripts/issue_context.py QUETZIA-004`. [#4](https://github.com/MauricioART/quetzia/issues/4) estaba abierto, con A y B pendientes, sin responsable, comentarios ni PR abierto relacionado. [La sesión A registró su alcance](https://github.com/MauricioART/quetzia/issues/4#issuecomment-8163255196).

La dependencia [#3](https://github.com/MauricioART/quetzia/issues/3) está aceptada y completada. Los PR [#63](https://github.com/MauricioART/quetzia/pull/63), [#64](https://github.com/MauricioART/quetzia/pull/64) y [#65](https://github.com/MauricioART/quetzia/pull/65) están en la historia de `main`. `e4f4a15` y la [revisión probada](../005-recuperacion-biblioteca/evidence.md) `bd7aaa6` tienen el mismo árbol `9bec1c9c73bdc2b9e4865c30bcb6a78cc976c81b`. Se mantienen las garantías de copia, WAL, exclusión de escritores, QZ-12 y procedencia explícita de políticas.

El solicitante autorizó consultar los apartados locales citados en la [especificación](spec.md). Solo se registran las decisiones del incremento. El solicitante aprobó el diseño en `6e3c599` antes de implementar.

## Opciones estudiadas

| Decisión propuesta | Evidencia y motivo | Alternativa descartada |
| --- | --- | --- |
| Una clave compartida entre puertos y una huella por solicitud | `CommandMeta.key` y el [contrato de 002](../002-nucleo-dart/contracts/local-ports.md) dan identidad y precedencia. El tipo pertenece a la huella. | Una tabla por comando permitiría reutilizar la misma identidad entre propietarios. |
| Canonizar en Dart puro y calcular SHA-256 en el adaptador | `quetzia_core` solo depende de contratos. `quetzia_storage` ya usa `crypto` para las migraciones. Se conserva el árbol de producción. | Añadir una biblioteca de hash al núcleo alteraría la paridad de dependencias. Duplicar serializadores entre propietarios haría divergir las comparaciones. |
| Recibo mínimo e inmutable | `_save` sobrescribe el borrador. La referencia privada ya viaja en la petición idéntica. Las revisiones de política y su resolución se almacenan juntas. | Leer el borrador actual devolvería R2 al repetir R1. Duplicar el cuerpo completo ampliaría la exposición y el tamaño de los lotes. |
| Mantener un solo escritor y abortar ante rechazo | `LibraryStore._write` ya ordena ambos puertos. `_transaction` confirma todo retorno normal, incluso `Err`. `PolicyConflict` ya provoca reversión. | Insertar la clave en una transacción previa dejaría reservas sin efecto. Escribir el evento después perdería avisos en un cierre. |
| Eventos solo por decisión del propietario | Guardar un borrador no equivale a enviarlo. `PolicyPorts` adapta metadatos sin activar una política. La cola se prueba con un propietario sintético sobre el mismo escritor. | Emitir eventos de evaluación o activación aquí atribuiría hechos inexistentes. |
| v3 aditiva con copia del formato de partida | `validateSchema` coteja catálogo e historial. `applyPolicySchema` y `MigrationBackup.create` están restringidos al salto 1→2. | Editar los scripts previos rompería las sumas registradas. Una base anexa impediría compartir la confirmación con el cambio. |

## Riesgos comprobables

- En `policy_metadata_test.dart` hay casos que reutilizan la misma operación con entradas distintas. Separar los identificadores en los ensayos de conflicto de revisión y conservar ensayos específicos de reutilización. Un rechazo previo sigue sin ocupar la clave.
- En `recovery_probe.dart` y `recovery_test.dart` la versión 3 representa el futuro. Actualizar los casos futuros a 4 y mantener una biblioteca v2 real con políticas, además de v1.
- El límite actual de 1.000 revisiones y 1 MiB por cuerpo permite lotes grandes. Tomar la instantánea antes de encolar y alimentar el resumen por fragmentos. Evitar otra copia completa y medir el coste con datos sintéticos.
- Una identidad opaca es sensible a mayúsculas y espacios. No recortar, concatenar con separadores ni usar la hora como clave. La autorización se basa en el ámbito real y las referencias, nunca en conocer la clave.
