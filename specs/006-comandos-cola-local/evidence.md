# Evidencia de QUETZIA-004-A · Confirmación y cola local

**Fecha** 2026-12-28 · **Base** `e4f4a15` · **Diseño aprobado** `6e3c599` · **Implementación** `dca07bc`

El solicitante aprobó la [especificación](spec.md) y el [plan](plan.md) antes de implementar. [Coordinación con MauricioART](https://github.com/MauricioART/quetzia/issues/4#issuecomment-8163643076). Se revalidó la aceptación de [#3](https://github.com/MauricioART/quetzia/issues/3) y el alcance de la sesión A. El [paquete #4](https://github.com/MauricioART/quetzia/issues/4) conserva B pendiente.

## Verificación local

Windows x64, Dart 3.14.4, SQLite 3.55.0, Drift 2.36.0, sqlite3 3.9.4 y test 1.32.0. Casos sintéticos en directorios temporales. Los comandos se ejecutan en cada paquete como indica la [guía](quickstart.md).

| Comprobación | Resultado |
| --- | --- |
| `dart test -p vm -p chrome --reporter json` en quetzia_core | 18 en VM y 18 en Chrome. Se cotejaron nombre y archivo en ambos informes, con cero omisiones. Incluye dos casos nuevos. |
| `dart test -r expanded --chain-stack-traces` en quetzia_storage | 97 casos aprobados en 175 s. Son 32 más que en la base de #3. |
| Formato y análisis | `dart format --output=none --set-exit-if-changed lib test` verificó 7 archivos del núcleo y 21 de almacenamiento. `dart analyze --fatal-infos` pasó en ambos. |
| Configuración | `python scripts/validate.py` aprobó seis pruebas, hashes y recorrido temporal de Spec Kit. |
| Compatibilidad | Se mantienen los contratos, el SQL de v1 y v2 y los lockfiles. La versión del adaptador pasó a 0.3.0. |

## Fallos reproducidos y resultados

| Requisitos | Antes de implementar o corregir | Comprobación final |
| --- | --- | --- |
| FR-001 a FR-003 · SC-001/002 | Faltaba el codificador compartido. Fallaron los seis primeros casos de comandos sin recibos. Una prueba posterior detectó que un cuerpo vacío ocultaba la denegación de acceso. | Mismo vector de bytes y resumen esperado. Se comprueba el ámbito antes de revelar el recibo. Una actualización posterior conserva el resultado histórico, la revisión vigente y la fecha original. La misma clave con distinto tipo, destino, versión esperada o cuerpo entra en conflicto. |
| FR-004 · SC-003 | El escritor previo carecía de emisión de eventos y confirmaba cualquier retorno normal. | Un rechazo tras mutar, un fallo al insertar recibo o una colisión en el último evento revierten la operación. La pérdida de respuesta tras confirmar retira la conexión y permite reintentar con la misma identidad. |
| FR-005 · SC-003 | El plan de consulta usaba el índice de operaciones y una ordenación temporal. | La consulta efectiva busca por la clave entera de secuencia. Dos lecturas con huecos y marcas de tiempo iguales mantienen orden e identidad. Se conserva una versión futura de evento. |
| FR-006 · SC-004 | Las pruebas iniciales observaron v2 en destino y ninguna copia al partir de v2. | Se validan alta, copias, v1→v3 y v2→v3, reversiones, doble reapertura, procedencia de políticas, QZ-12, recibos ilegibles y rechazo de v4 visible solo en WAL. |

### Fronteras de confirmación

`test/command_probe.dart` ejecuta en un proceso hijo el escritor de producción con un propietario sintético. Se ensayaron cuatro salidas abruptas para cada cantidad de eventos (0, 1 y 2). En cada caso se abre dos veces la biblioteca y se contrasta el estado antes y después de repetir la solicitud.

| Salida del hijo | Al volver a abrir | Tras el reintento |
| --- | --- | --- |
| Tras mutar, tras el recibo o tras insertar eventos, antes de confirmar | Cero cambios parciales, recibos y eventos | Un cambio, un recibo y el conjunto completo |
| Tras confirmar, antes de devolver el resultado | Cambio, recibo y eventos presentes | Mismas filas, posiciones, identidades y avisos |

El lote sintético de 1.000 revisiones se registró en 7 157 ms durante la ejecución concurrente de la suite en Windows. Se midió la llamada completa, incluida la preparación. Es una observación local, sin umbral de rendimiento acordado.

## Límites de la verificación

Los cierres simulan terminación de proceso. Los puertos de borradores y metadatos generan cero eventos de negocio. El propietario de prueba cubre la ruta con eventos. El [contrato de lectura](contracts/comandos.md) permite a B recuperar sobres. Sigue pendiente probar efectos de consumidores, reanudación del despacho y esperas persistidas en B.

## Matriz Storage del PR #66

La matriz verificó el commit `d683227` (código `dca07bc`). Se aprobaron formato, análisis y 97 pruebas de almacenamiento en cada plataforma, con Dart 3.14.4 y SQLite 3.55.0.

- [Ubuntu 24.04 x64](https://github.com/MauricioART/quetzia/actions/runs/52383561827/job/162029966774).
- [macOS 15 ARM64](https://github.com/MauricioART/quetzia/actions/runs/52383561827/job/162089606508). El reintento pasó las 97 pruebas en 2 min 6 s.
