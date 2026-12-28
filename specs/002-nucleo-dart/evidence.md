# Evidencia de implementación · QUETZIA-002-A

- **Fecha** 2026-12-28 UTC.
- **Código comprobado** `e6242c53cbacdaf2f8929a8db5a3ab638d773346` en `feat/quetzia-002-a-nucleo-dart`, sobre `main` en `87057f4`.
- **Entorno** Windows 11 26H2 x64, compilación 26300.10251. Dart 3.14.4 estable, Chrome 159.0.8154.113, `package:test` 1.32.0 y Spec Kit 1.5.1.
- **Coordinación** Se verificó el [cierre de QUETZIA-001](https://github.com/MauricioART/quetzia/issues/1) y la [asignación a MauricioART](https://github.com/MauricioART/quetzia/issues/2#issuecomment-8140429239). El solicitante aprobó la especificación y el plan en la sesión de trabajo.

## Verificaciones

| Criterio | Comando o comprobación | Resultado observado |
| --- | --- | --- |
| FR-001, SC-002 | `dart pub deps --no-dev` en ambos paquetes. Revisión de entradas de producción, imports y firmas públicas. | Salida 0 en ambos listados. `quetzia_contracts` carece de dependencias de paquetes. `quetzia_core` depende únicamente de `quetzia_contracts`. El único import de producción es el paquete interno. El ejecutor `test` es de desarrollo. |
| FR-002 a FR-005, FR-007, SC-001 y SC-003 | `dart test -p vm --reporter json` y `dart test -p chrome --reporter json`, desde `packages/quetzia_core`. | Ambas ejecuciones devolvieron 0. Los 14 nombres de prueba coinciden, agrupados en tres archivos, con 14 aprobados y cero omitidos en cada entorno. |
| FR-007 | `exact_threshold_test.dart` dentro de la misma suite. | Los casos por debajo, en y por encima del umbral coinciden. La prueba separa valores adyacentes con producto fuera del rango entero exacto de JavaScript y rechaza denominadores cero y negativos. |
| FR-006, SC-004 | `dart pub get --offline` en contratos y `dart pub get --offline --enforce-lockfile` en núcleo. Formato con `--output=none --set-exit-if-changed` y análisis con `--fatal-infos`. | Salida 0 en todos los comandos. La resolución conservó el lockfile, el formato indicó cero cambios y el análisis informó cero hallazgos. |
| Constitución y flujo | `python scripts/validate.py` y comprobación de prerrequisitos de Spec Kit. | Seis pruebas de gobernanza y comprobaciones de configuración, hashes y flujo de Spec Kit aprobadas. |

La cobertura de líneas ejecutables en VM fue **47/49 (95,9 %)**. La medición incluye los dos paquetes mediante `--coverage-path=.dart_tool/quetzia-vm.lcov '--coverage-package=^quetzia_(core|contracts)$'`.

## Evidencia TDD

| Casos | Fallo inicial observado | Resultado de implementación |
| --- | --- | --- |
| IDs, revisiones, resultados, páginas, reloj y umbral exacto | `8f9379e`. La VM señaló que las dos bibliotecas todavía no existían y falló al cargar ambos archivos de prueba. | `84ad406`. Nueve pruebas aprobadas en VM. |
| Contextos y puertos de lectura y comando durable | `133c971`. La VM falló al cargar el archivo de puertos porque los tipos requeridos todavía no existían. | `e6242c5`. Catorce pruebas aprobadas en VM y en Chrome. |

## Condiciones y entrega

El compilador de pruebas de Chrome falló dentro del sandbox al interpretar `#` en la ruta temporal. Se fijaron `TEMP` y `TMP` a un directorio local del checkout. Chrome también falló al arrancar dentro del sandbox de Codex. La ejecución final se hizo fuera de ese sandbox, con Chrome headless, un perfil temporal de pruebas y el servidor local del ejecutor.

La implementación y la evidencia quedan en la rama local. El [issue QUETZIA-002](https://github.com/MauricioART/quetzia/issues/2) sigue abierto. QUETZIA-002-B conserva la paridad integrada de operaciones de umbral y orden y la verificación del árbol de dependencias del paquete.
