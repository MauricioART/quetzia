# Investigación · QUETZIA-002-B

## Paridad

La tarjeta A expone la comparación exacta y una página que conserva la secuencia suministrada por el propietario. Se compondrán ambas operaciones mediante un conjunto de observaciones sintéticas y una clave de orden de referencia extraída de Mastery. Comparar por instante UTC, secuencia e ID en descenso permite aislar las colisiones de cada nivel. Usar un reloj fijo en los datos y repetir con entrada permutada reduce la dependencia accidental del orden de entrada.

La alternativa de introducir un ordenador en la biblioteca de producción ampliaría el contrato de A. Los casos integrados de los motores previstos en INT-T14 requieren sus implementaciones y se verifican en sus paquetes.

## Árbol y fuentes

Usar `dart pub deps --no-dev` en los dos paquetes para observar el cierre resuelto de producción. Inspeccionar además todas las directivas y firmas de `lib/`, pues las importaciones del SDK no son paquetes de Pub. Consultar también el manifiesto del ejecutor para acreditar la clasificación de `test` y sus transitivas.

El informe conserva la salida de esas comprobaciones. El flujo Governance del repositorio valida la configuración. La evidencia VM/Chrome de esta tarjeta procede de la ejecución local del mismo conjunto de casos.
