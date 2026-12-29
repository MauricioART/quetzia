# Investigación · QUETZIA-004-B

## Base verificada el 28 de diciembre de 2026

Se actualizó la caché con `scripts/sync_issues.py` y se consultó `scripts/issue_context.py QUETZIA-004`. Se verificaron en GitHub el estado, las tarjetas, los responsables y comentarios de [#4](https://github.com/MauricioART/quetzia/issues/4). Se registró la [sesión B](https://github.com/MauricioART/quetzia/issues/4#issuecomment-8168470543). La dependencia [#3](https://github.com/MauricioART/quetzia/issues/3) tiene aceptación explícita.

El [PR #66](https://github.com/MauricioART/quetzia/pull/66) integró A mediante squash. Los árboles de `fd25187` y `891c1c5` coinciden en `c2fb1b54a0c9c552d89f71f0e3dd6a80784dd21d`. El [contrato de A](../006-comandos-cola-local/contracts/comandos.md) conserva la cola y separa la posición de lectura de la entrega. El [ADR 0003](../../docs/adr/0003-identidad-comandos.md) fija la identidad de los comandos entre propietarios.

## Decisiones propuestas

| Decisión | Evidencia y motivo | Alternativa considerada |
| --- | --- | --- |
| Una fila por consumidor y evento en v4 | En v3, `outbox.event_id` ya es único y el archivo pertenece a una biblioteca. Un mismo evento puede interesar a varios módulos. | Un indicador global mezclaría consumidores. El último número leído perdería esperas anteriores. |
| Compartir la cola de escritura de `LibraryStore` | `_write` serializa operaciones, drena al cerrar y retira conexiones inciertas. `runCommand` revierte todo rechazo. Una espera requiere una escritura confirmada sin efecto de dominio. | Una segunda conexión de escritura rompe la exclusión asumida. Devolver un error dentro de la escritura perdería la espera. |
| Recorridos acotados y recuperación desde hechos confirmados | `readOutbox` pagina por secuencia. Una sucesora puede tener una posición menor que su predecesora. | Repetir siempre la primera página impide avanzar. Persistir una posición como confirmación pierde eventos tras un corte. |
| Validar la versión antes de decodificar referencias | En `lib/src/outbox.dart` se interpreta `refs_json` antes de conocer el consumidor. Una referencia incompatible puede hacer fallar una página entera. | Rechazar la página completa bloquea trabajo independiente. Ignorar eventos desconocidos elimina evidencia de espera. |
| Reusar los comandos durables al cruzar propietarios | Tras el commit del segundo módulo, la respuesta puede perderse. A ya ofrece recuperación con clave y carga idénticas. | Mantener una transacción abierta durante la llamada puede bloquear al otro propietario, que utiliza la misma cola. |
| Mantener el catálogo histórico y añadir una migración | `applyPendingSchemas` termina actualmente en v3. El paso histórico debe continuar registrando versión 3 al incorporar v4. | Cambiar los scripts históricos invalidaría sus sumas y las bibliotecas aceptadas. |

La propuesta concreta el ADR 0003 y los apartados de entrega local usados para A. No introduce infraestructura externa ni altera la identidad de los comandos.
