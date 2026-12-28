# ADR 0003 · Identidad compartida y repetición de comandos durables

**Estado** Aceptada como parte del plan de QUETZIA-004-A en `6e3c599` · **Fecha** 2026-12-28 · [QUETZIA-004-A](https://github.com/MauricioART/quetzia/issues/4)

## Contexto

Los [puertos locales](../../specs/002-nucleo-dart/contracts/local-ports.md) separan lecturas y escrituras, y comparten la clave de operación. La pérdida de una respuesta puede ocurrir después de modificar un recurso. Una lectura posterior podría devolver una revisión diferente.

## Decisión

Mantener en todos los propietarios la identidad compuesta por biblioteca, actor y operación. Usar una única codificación canónica versionada en el núcleo puro. El adaptador calcula SHA-256 sobre esos bytes. El tipo de comando, destino, versión, revisión esperada y cuerpo participan en la comparación.

Cada propietario autoriza antes de recuperar el recibo y aporta un códec estable de su resultado. Una operación nueva confirma sus efectos, recibo y eventos declarados bajo el mismo escritor. El consumidor mantiene su propio estado de entrega.

## Alternativas y consecuencias

Separar claves por tipo ocultaría reutilizaciones accidentales. Usar solo la revisión actual impediría recuperar el resultado original. Guardar la respuesta completa y el cuerpo duplicaría datos privados. Confirmar la cola aparte permitiría perder el evento.

Los propietarios deben conservar lectores de formatos anteriores o migrar sus recibos antes de cambiar su interpretación. Se preserva el árbol de dependencias del núcleo. La retención de recibos condiciona cualquier depuración futura. No se presupone entrega única a consumidores.

## Validación

Revisar los [vectores y la matriz de fallos](../../specs/006-comandos-cola-local/quickstart.md) y el [contrato](../../specs/006-comandos-cola-local/contracts/comandos.md). Exigir igualdad de bytes en VM y Chrome, conflicto entre tipos, autorización vigente y recuperación después de un corte. Ver [evidencia](../../specs/006-comandos-cola-local/evidence.md).
