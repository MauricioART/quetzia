# Evidencia local · QUETZIA-005-B

[Paquete #5](https://github.com/MauricioART/quetzia/issues/5) · [Guía reproducible](quickstart.md) · [Contrato](contracts/sesion.md) · [Tareas](tasks.md)

**Base y revisión.** 2026-12-29. `main` en `61174db` tras integrar #68, diseño aprobado en `3dcb7da` e implementación en `7231af7`. La dependencia #3 figura completada. Se usó Windows x64 10.0.26300, Dart 3.14.4, SQLite 3.55.0 con sqlite3 3.9.4 y Drift 2.36.0. Los perfiles, permisos y referencias de material son sintéticos. Las bibliotecas son archivos SQLite reales en directorios temporales.

## Resultados en Windows

| Comprobación | Resultado |
| --- | --- |
| `dart pub get --offline --enforce-lockfile` | Resuelto con la caché local. Se mantuvo el archivo de bloqueo. |
| Formato y análisis | 36 archivos sin cambios de formato. `dart analyze --fatal-infos` sin incidencias. |
| `dart test test/profile_navigation_test.dart -r expanded` | 17 pruebas aprobadas. |
| `dart test -j 2 -r expanded --chain-stack-traces` | 181 de 181 pruebas aprobadas en 8 min 38 s. |
| Gobernanza y documentación | Seis pruebas de `python scripts/validate.py` aprobadas. Spec Kit identifica el directorio 009, el plan y las tareas. `git diff --cached --check` limpio. |

La primera regresión detectó dos expectativas de v4. El lector de prueba de la cola intentaba escribir la versión anterior en una conexión de solo lectura y el catálogo esperaba trece tablas. El lector ahora usa la versión de la aplicación. El control del catálogo exige catorce tablas y verifica la clave externa de navegación. Ambos casos pasaron por separado tras la corrección.

## Evidencia por criterio

| Criterio | Resultado observado |
| --- | --- |
| SC-001 | Al pasar de A a B y volver a A se retiraron las referencias antiguas. Las lecturas de estudio y políticas en curso se rechazaron, incluida una respuesta de caché pendiente. Un segundo cambio concurrente se rechazó. |
| SC-002 | Un destino ocupado conservó la selección anterior y aceptó un reintento tras liberar el bloqueo. El cierre durante la resolución impidió publicar el destino. Una visita admitida se confirmó en su origen. Las respuestas tardías de envío y recuperación dejaron intactas las tablas de entrega y eventos de B. |
| SC-003 | Dos reaperturas por perfil recuperaron las posiciones de cada biblioteca. En el recorrido instrumentado se observaron cero intentos de `Socket.connect` y `Socket.startConnect` de Dart. El resolver local verificó el permiso al guardar, ofrecer y aceptar. Las visitas dejaron cero eventos de aprendizaje. |
| SC-004 | El par ajeno, un permiso retirado, una revisión cambiada, una posición dañada y la falta de resolver impidieron usar la referencia. Una revocación temporal durante la activación canceló la publicación aunque el permiso se recuperara. |
| SC-005 | Un proceso hijo salió antes y después de confirmar la posición. Dos reaperturas recuperaron la fila esperada en cada caso. Repetir la operación conservó un recibo por visita. Una excepción SQLite de disco lleno inyectada después de insertar el recibo revirtió la escritura y permitió reintentar. Se ensayaron también migraciones desde v1–v4, interrupciones durante v5 y rechazo de v6. |

Las pruebas reprodujeron la devolución de una vista tras retirar permisos, una oferta desactualizada mientras se guardaba otra visita y la pérdida de la indicación de reapertura tras una confirmación incierta. La corrección comprueba la sesión antes de devolver la vista, espera las escrituras admitidas y conserva el error de reapertura para que el cliente pueda repetir la misma operación.

## Tiempos observados

Muestra de la ejecución dirigida de navegación bajo carga concurrente. Una biblioteca local con un perfil, dos reaperturas y contenido de control. Duraciones en milisegundos.

| Posición | Apertura | Consulta de continuación | Cierre |
| --- | ---: | ---: | ---: |
| Ausente | 142,421 | 2,555 | 11,678 |
| Guardada | 143,690 | 2,378 | 5,588 |

La consulta mide la preparación de la oferta. El guardado y la apertura del bloque se ensayan fuera del intervalo. Son dos muestras individuales.

## Pendientes

T013 requiere la matriz Ubuntu y macOS del PR de B. T014 y las comprobaciones de producto pendientes de A requieren el host de escritorio y el contenido distribuido. El host debe suministrar permisos locales vigentes, comunicar revocaciones, retirar las vistas al invalidarse la sesión y revalidar antes de cargar material. Falta observar interfaz, foco, lector de pantalla, red del proceso completo y acceso a credenciales en esa composición. El issue #5 sigue abierto.
