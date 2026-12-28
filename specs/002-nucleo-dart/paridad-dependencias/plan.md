# Plan de verificación · QUETZIA-002-B

**Rama** `test/quetzia-002-b-paridad` · **Base** `2b02f39` · [Especificación](spec.md)

## Contexto técnico

Verificación sobre Dart 3.14.4, Chrome y el ejecutor `test` ya resuelto por la tarjeta A. La implementación de producto y sus manifiestos se consumen desde `main`. El incremento agrega una prueba de integración de los contratos comunes y el informe de verificación.

## Comprobación constitucional

| Principio | Evidencia prevista |
| --- | --- |
| I · Trazabilidad | Issue #2, tarjeta B y referencias de diseño delimitadas. |
| II · Núcleo independiente | Cierre transitivo resuelto y revisión de las fuentes de producción. |
| III · Determinismo | Fronteras exactas, UTC fijo y desempates por secuencia e ID con entradas permutadas. |
| IV · Privacidad | Identificadores e instantes sintéticos. |
| V · Entrega comprobable | Resultados de la misma suite en VM y Chrome, análisis, formato y validación del repositorio. |

La tarjeta es de verificación. Su cambio ejecutable permanece en las pruebas y conserva los contratos y el comportamiento de producción.

## Archivos y método

- `packages/quetzia_core/test/operation_parity_test.dart` cubre la frontera inclusiva con `ExactThreshold.meets`. También pasa una página por los tipos públicos con una secuencia sintética ordenada y decisiones de umbral.
- La clave de orden reside en el caso de prueba. Se cotejan dos entradas de distinto orden contra una única secuencia esperada.
- La [guía de repetición](quickstart.md) incluye los comandos del árbol y del ejecutor. Los resultados se registran en `evidence.md`.
- La [investigación](research.md) conserva las decisiones de verificación. Las [tareas](tasks.md) delimitan el incremento.
