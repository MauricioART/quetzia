# Validación de QUETZIA-004-B · Despacho local

## Línea base verificada

El 28 de diciembre de 2026 se verificó `fd25187` en Windows x64, Dart 3.14.4 y SQLite 3.55.0. El código corresponde a A integrada. El repositorio usa Spec Kit 1.5.1 con scripts Python.

| Comprobación | Resultado observado |
| --- | --- |
| `python scripts/validate.py` | Seis pruebas correctas, validación de hashes y recorrido temporal de Spec Kit aprobado. |
| `dart pub get --offline --enforce-lockfile` en almacenamiento | Resolución correcta con la caché local. |
| `dart analyze --fatal-infos` | Sin incidencias en almacenamiento. |
| `dart test -r expanded --chain-stack-traces` | 95 de 97 en 236 s. Dos procesos hijos terminaron con código 255 al cargar sqlite3.dll (Windows 126), antes de los cortes `schemaApplied` y `commandsApplied`. |
| Repetición aislada con el comando siguiente | 2 de 2 en 45 s, con dos reaperturas por caso. La causa de la indisponibilidad temporal de la biblioteca nativa sigue sin determinarse. |

Estos resultados documentan el punto de partida. La evidencia de B se registra por separado en `evidence.md`.

## Reproducción

Desde la raíz del worktree con Python, Dart 3.14.4 y acceso a las dependencias fijadas y al componente nativo de SQLite. En Windows se puede usar `py -3` para Python. Las pruebas usan bibliotecas sintéticas temporales.

```powershell
python scripts/validate.py
python .specify/scripts/python/check_prerequisites.py --json --require-spec
Set-Location packages/quetzia_storage
dart pub get --offline --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test
dart analyze --fatal-infos
dart test -r expanded --chain-stack-traces
dart test test/recovery_test.dart -j 1 -n 'US1 exit at (schemaApplied|commandsApplied)' -r expanded --chain-stack-traces
dart test test/dispatch_test.dart -j 1 -r expanded --chain-stack-traces
Set-Location ../..
git diff --check
```

## Matriz prevista para B

Registrar el fallo inicial de cada prueba, el resultado final, la plataforma y la revisión probada. Usar el recorrido de apertura y confirmación de la biblioteca, el escritor real, consumidores sintéticos y un reloj controlado. Contar filas de efecto, recibos, eventos y marcas después de cada corte.

| Historia y criterio | Escenario | Resultado esperado |
| --- | --- | --- |
| US1 · FR-001/002 · SC-001 | Confirmar un evento y terminar el proceso antes de despertar el despacho. Reabrir con dos consumidores y dos solicitudes simultáneas para el primero. | Un efecto y una marca por consumidor. El productor conserva un único evento. Repetir el comando con otra carga da conflicto. |
| US1 · FR-002 · SC-001 | Terminar el proceso tras el efecto local, tras la marca sin confirmar y justo después de confirmar. Reabrir dos veces por corte. | Antes de confirmar se recuperan juntos efecto y marca. Después se reconocen ambos sin repetir. Un rechazo parcial revierte los cambios. |
| US1 · FR-003 · SC-002 | Un segundo propietario confirma y se pierde la respuesta. Repetir dos veces, luego ensayar carga incompatible y cierre mientras se espera la respuesta. | Un cambio en destino y un recibo. La marca local exige éxito. El conflicto sigue diagnosticable y una respuesta tardía no alcanza otra apertura. |
| US2 · FR-004/005 · SC-003 | Entregar X2 antes de X1 y luego Y1 con página de uno. Comprobar el registro de espera en disco tras dos aperturas. Añadir X1. | Y1 avanza. X2 conserva la referencia exacta y se procesa una vez después de X1. La marca de otro consumidor o entidad no satisface la espera. |
| US2 · FR-004/005 · SC-003 | Ensayar recuperación desde el propietario, predecesora ausente, ciclo, fechas iguales, huecos y página inicial completa de esperas. | El recorrido termina sin bucle. El trabajo independiente avanza. Un evento recuperado por su propietario habilita una nueva pasada. |
| US3 · FR-005/006 · SC-004 | Anteponer a un evento válido una versión desconocida con referencias incompatibles. Revocar acceso antes de la consulta y durante la entrega. Recuperar soporte o autorización. | Motivo técnico persistido en ámbito permitido, cero exposiciones o efectos indebidos. El evento válido avanza y el pendiente se recupera una vez. |
| US3 · FR-007 · SC-005 | Partir de v1, v2 y v3 con datos de control, incluyendo en v3 recibos y eventos con huecos. Interrumpir la actualización antes y después del commit. Probar v5 solo en WAL. | Copia íntegra del origen, conservación del historial y de la secuencia, cero marcas inferidas. Rechazo de v5 sin modificar el original. |

Repetir la suite de almacenamiento en Windows y en la matriz de Ubuntu 24.04 y macOS 15. Contrastar planes de consulta y número de pasadas con historial ya completado y cadenas invertidas. Para cerrar el paquete, vincular resultados de B y [evidencia de A](../006-comandos-cola-local/evidence.md) con cada criterio de [#4](https://github.com/MauricioART/quetzia/issues/4).
