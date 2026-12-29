# Evidencia local · QUETZIA-005-A

[Issue #5](https://github.com/MauricioART/quetzia/issues/5) · [Plan aprobado](plan.md) · [Guía reproducible](quickstart.md) · [Tareas](tasks.md)

Se verificó el adaptador de almacenamiento de la revisión `0a8fd74c484c621cb1dc6b90ee1be2336bfe55d7` sobre la base `edbabd3`. La dependencia [#3](https://github.com/MauricioART/quetzia/issues/3) figura como completada. El diseño aprobado corresponde a `b697a0d`.

## Entorno y alcance

Windows x64 10.0.26300, Dart 3.14.4 estable, Drift 2.36.0 y paquete sqlite3 3.9.4. Se usaron una raíz temporal por escenario, SQLite en disco, reloj fijo e identificadores y contenido de prueba. Las únicas fuentes de contenido ensayadas fueron bytes locales con ID, versión y huella conocida. El esquema del registro es v1. La biblioteca mantiene v4 y las migraciones de #3 y #4.

| Comprobación | Resultado observado |
| --- | --- |
| `python scripts/validate.py` y comprobación de requisitos de Spec Kit | Seis pruebas aprobadas. Spec Kit identifica `008-perfil-local`, las tareas y los documentos de diseño. |
| `dart pub get --offline --enforce-lockfile` | Resolución local sin cambiar dependencias ni archivo de bloqueo. La preparación inicial de la biblioteca nativa requirió acceso al artefacto de SQLite. |
| Formato, análisis con `--fatal-infos` y `git diff --cached --check` | 33 archivos Dart revisados sin cambios de formato, análisis limpio y sin errores de espacios. |
| Perfiles y ciclo de vida en serie | 30 de 30 pruebas aprobadas en 30 segundos. |
| Regresión de `quetzia_storage` | 155 de 155 pruebas aprobadas en 5 min 26 s. Incluye almacenamiento, migraciones, comandos, cola y perfiles. |

## Casos observados

| Criterio | Prueba y observación |
| --- | --- |
| SC-001 · FR-001/002 | La consulta inicial no creó perfiles ni archivos. El alta vacía ofreció incorporar contenido. Con fuente local verificada ofreció elegir una meta. Hubo pruebas de fuente ausente, huella incorrecta y alteración posterior. Se comprobó la resolución de directorios con entornos inyectados de los tres sistemas. |
| SC-002 · FR-003 | Dos solicitudes simultáneas devolvieron el mismo recibo. Cambiar el nombre o la opción inicial produjo conflicto. Repetir un alta confirmada conservó la selección posterior. El proceso que perdió la reserva del primer arranque recibió `in_use`. |
| SC-003 · FR-003/004 | Doce terminaciones reales de proceso cubrieron la preparación y publicación del catálogo, la transacción de reserva antes y después de confirmar, la creación del archivo, el esquema, el lector, la instalación, la preparación validada, la promoción y la activación antes y después de confirmar. Se comprobó la recuperación aun sin el instalador después del corte de instalación. Las ubicaciones ambiguas y los restos se conservaron. La falta de espacio se simuló con una excepción de sistema de archivos. |
| SC-004 · FR-001/005/007 | Dos homónimos resultaron distinguibles. Se rechazaron el par cruzado, el permiso revocado, la redirección por unión de Windows, el archivo ausente y la versión futura. La revocación durante la consulta de entrada dejó intacta la preferencia previa. La migración de una biblioteca v1 conservó el borrador. |
| SC-005 · FR-006/007 | El segundo proceso recibió ocupación en la biblioteca abierta. El registro mantuvo sus bytes. Al liberar la sesión el otro proceso abrió el par, y su salida abrupta permitió reabrirlo. La apertura sin activar produjo cero efectos y dos reaperturas activadas produjeron una sola entrega. Se revisaron errores con centinelas sintéticos. |

## Fallos reproducidos

Una excepción al abrir el lector después de confirmar la creación borraba la biblioteca. Se preserva el archivo desde el inicio de la transacción salvo reversión verificada. También se reprodujeron y corrigieron una reserva de perfil denegada, la reutilización de una preparación previa vacía y el intento de inicializar sobre un diario huérfano. Las pruebas se encuentran en [profile_registry_test.dart](../../packages/quetzia_storage/test/profile_registry_test.dart).

En Windows, ejecutar cada proceso de corte con `dart run` produjo fallos intermitentes de carga de `sqlite3.dll` (126). La [prueba de ciclo de vida](../../packages/quetzia_storage/test/profile_lifecycle_test.dart) compila una vez el ejecutable de prueba con su biblioteca nativa y exige el código de salida de cada punto de corte. Se ensayó una unión de directorio en Windows porque crear enlaces simbólicos requería privilegios adicionales.

## Arranque medido

[Programa de medición](../../packages/quetzia_storage/test/profile_measure.dart). Se creó una biblioteca vacía real por perfil. Cada volumen se consultó desde un proceso nuevo que repitió la operación una vez. Duraciones en milisegundos.

| Perfiles | Listar en frío | Reabrir en frío | Listar en caliente | Reabrir en caliente |
| ---: | ---: | ---: | ---: | ---: |
| 1 | 431,751 | 218,298 | 13,181 | 107,297 |
| 100 | 239,942 | 135,109 | 15,466 | 44,919 |

Estas muestras puntuales se tomaron con otras pruebas concurrentes. Se excluyó el lanzamiento del proceso y se conservó la caché del sistema. No permiten concluir que el tiempo disminuya con el volumen.

## Pendiente de aceptación

T013 y T014 siguen abiertas. Faltan la matriz Ubuntu y macOS, la composición con directorios reales de usuario, la fuente distribuida y la observación de red, credenciales e interfaz en una aplicación integrada. El host aportará la consulta de contenido y metas actuales mediante `resolveEntry`. La entrega local solo acredita los recorridos del adaptador y las fuentes de control. QUETZIA-005-B conserva el cambio en caliente, la limpieza de contexto y la reanudación del último bloque autorizado. El paquete #5 permanece abierto.
