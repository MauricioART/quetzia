# Evidencia · QUETZIA-002-B

- **Fecha** 2026-12-28 UTC.
- **Revisión probada** `500927ffb428398d28e953214b9cc538e84f950e`, basada en `main` `2b02f39`. QUETZIA-001 está completado y QUETZIA-002-A está integrada mediante el PR #61. [QUETZIA-001](https://github.com/MauricioART/quetzia/issues/1) · [PR #61](https://github.com/MauricioART/quetzia/pull/61)
- **Entorno** Windows 11 26H2 x64, compilación 26300.10251. Dart 3.14.4, Chrome 159.0.8154.113, `test` 1.32.0 y Spec Kit 1.5.1.
- **Coordinación** MauricioART es el responsable de seguimiento y revisión de la sesión B. [Registro en el issue #2](https://github.com/MauricioART/quetzia/issues/2#issuecomment-8142779816)

## Paridad observada

| Comando en `packages/quetzia_core` | Resultado |
| --- | --- |
| `dart --suppress-analytics test -p vm --reporter json` | Salida 0. 16 casos aprobados, 0 omitidos, 4 archivos. |
| `dart --suppress-analytics test -p chrome --reporter json` | Salida 0. Los mismos 16 casos aprobados, 0 omitidos, 4 archivos. |

Se cotejaron los nombres y resultados de los dos informes JSON por archivo. Chrome se ejecutó en modo headless fuera del sandbox de Codex, con un directorio temporal del checkout y el servidor local de `package:test`.

El [caso de umbral](../../../packages/quetzia_core/test/operation_parity_test.dart) usa escala `1000000`, umbral escalado `800000` y denominador `9007199254740993`. Los tres numeradores de la tabla difieren en una unidad.

| Numerador | VM | Chrome |
| --- | --- | --- |
| `7205759403792794399999` | Rechazado | Rechazado |
| `7205759403792794400000` | Aceptado | Aceptado |
| `7205759403792794400001` | Aceptado | Aceptado |

El caso de orden compara la página obtenida desde dos órdenes de entrada. Ambos destinos produjeron la siguiente secuencia, con IDs sintéticos abreviados por sufijo.

| Posición | Instante UTC original | Secuencia original | ID | Umbral |
| --- | --- | --- | --- | --- |
| 1 | `07:00:01` | 2 | `0004` | Rechazado |
| 2 | `07:00:01` | 2 | `0003` | Aceptado |
| 3 | `07:00:01` | 1 | `0008` | Aceptado |
| 4 | `07:00:00` | 99 | `0009` | Aceptado |

La clave de orden se aplica en el caso sintético. Los tipos `ExactThreshold` y `Page` ejercitan el contrato disponible. Los resultados de dominio, vencimiento y selección de la siguiente tarea se verifican al integrar sus motores. Governance conserva su comprobación de configuración.

## Árbol de dependencias

`dart --suppress-analytics pub deps --no-dev` devolvió código 0 y mostró un único vínculo entre los paquetes de producción.

```text
Paquete quetzia_core
quetzia_core 0.1.0
└── quetzia_contracts 0.1.0

Paquete quetzia_contracts
quetzia_contracts 0.1.0
```

La revisión incluyó las dos fuentes de `lib/` y sus firmas. La única directiva de importación, exportación o inclusión de partes es `import 'package:quetzia_contracts/quetzia_contracts.dart';` en el núcleo. El cierre de producción carece de Flutter, Drift, E/S, FFI, APIs del navegador y plugins.

El manifiesto, el lockfile y `dart pub deps --json` clasifican `test` como dependencia de desarrollo. El paquete `io` aparece bajo `test` en el grafo completo y queda fuera del árbol de producción.

## Comprobaciones adicionales

- `dart pub get --offline` resolvió ambos paquetes y `--enforce-lockfile` conservó el lockfile del núcleo. Los dos comandos devolvieron 0.
- El formato pasó con cero cambios. `dart analyze --fatal-infos` pasó sin hallazgos en ambos paquetes.
- `python scripts/validate.py` aprobó las seis pruebas de gobernanza y la comprobación del flujo Spec Kit.
- El [issue #2](https://github.com/MauricioART/quetzia/issues/2) sigue abierto.
