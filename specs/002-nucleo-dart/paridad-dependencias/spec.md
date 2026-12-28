# Especificación · QUETZIA-002-B, paridad y dependencias

**Rama** `test/quetzia-002-b-paridad` · **Base** `2b02f39` · **Fecha** 2026-12-28 UTC

**Estado** Verificada localmente. [Evidencia](evidence.md)

**Alcance** [QUETZIA-002-B, issue #2](https://github.com/MauricioART/quetzia/issues/2). Verificar el núcleo integrado por la tarjeta A y registrar los resultados observados.

## Escenarios de uso y pruebas

### Historia 1 · Comparar resultados exactos (P1)

Quien mantiene el núcleo puede ejecutar la misma suite sobre datos sintéticos y comprobar el resultado en cada entorno.

1. Dada una fracción un entero por debajo, igual o un entero por encima del umbral al multiplicar por el denominador, la comparación rechaza la primera y acepta las otras dos. Los operandos superan el rango entero exacto de JavaScript.
2. Dadas observaciones con instante UTC, secuencia e ID originales, el caso de prueba ordena esas claves de mayor a menor. Un cambio del orden de entrada produce la misma página de resultados. Las puntuaciones incluyen decisiones distintas en torno al umbral.
3. VM y Chrome ejecutan los mismos casos sin omisiones y cada caso valida la misma expectativa.

### Historia 2 · Verificar el límite del núcleo (P1)

Quien revise la entrega puede reconstruir el árbol de producción y detectar dependencias de plataforma.

1. Dadas las dependencias resueltas desde los manifiestos, el árbol de producción de `quetzia_core` tiene como único hijo a `quetzia_contracts`, que carece de dependencias de paquetes.
2. Dadas todas las fuentes de producción de ambos paquetes, sus directivas y firmas no incluyen Flutter, E/S, Drift, FFI, APIs del navegador o plugins.
3. El informe identifica la revisión, el entorno, los comandos y los resultados. Distingue el ejecutor de pruebas y sus transitivas de las dependencias de producción.

## Requisitos

- **FR-001**. Ejecutar una suite compartida con decisiones por debajo, en y por encima de un umbral exacto, con operandos grandes.
- **FR-002**. Probar el orden descendente por instante original, secuencia e ID en una página de resultados sintéticos, incluyendo empates y entradas permutadas.
- **FR-003**. Registrar los árboles de producción de ambos paquetes y comprobar sus manifiestos y directivas de producción.
- **FR-004**. Registrar la revisión, el entorno, los comandos y los resultados de las pruebas y comprobaciones. Mantener abierto el issue #2.

## Criterios de éxito

- **SC-001**. La suite completa termina con código cero en VM y Chrome. Los nombres de los casos aprobados coinciden y no hay omisiones.
- **SC-002**. Los dos árboles observados y las directivas revisadas satisfacen los límites de plataforma. Los resultados se pueden reproducir con los manifiestos y el lockfile.
- **SC-003**. La evidencia distingue el orden reproducido por el caso sintético y las capacidades disponibles en el núcleo. Las pruebas funcionales integradas de los motores corresponden a los paquetes de esos motores.

## Dependencias y referencias

- [QUETZIA-001](https://github.com/MauricioART/quetzia/issues/1) se cerró con aceptación. La tarjeta A se integró en `main` mediante el [PR #61](https://github.com/MauricioART/quetzia/pull/61).
- Fuentes locales consultadas. Diseño técnico, Núcleo reutilizable y Contrato de entrega. Mastery §§4.1 y 5. Guía de integración, INT-T14. Backlog MVP §14.
