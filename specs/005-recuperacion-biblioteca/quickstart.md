# Guía de validación prevista · QUETZIA-003-C

**Estado** Escenarios para la implementación. Los resultados de partida de A/B se indican en la [investigación](research.md).

## Entorno

Usar Dart 3.14.4, Python 3.12 y un directorio temporal local con permisos de escritura. Solo datos sintéticos. La primera ejecución puede necesitar acceso a la biblioteca nativa de SQLite. Desde la raíz del worktree, con las dependencias de la aplicación disponibles, ejecutar en orden.

```text
python scripts/validate.py
python .specify/scripts/python/check_prerequisites.py --json
cd packages/quetzia_storage
dart pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test
dart analyze --fatal-infos
dart test -r expanded --chain-stack-traces
```

Para aislar los casos de C una vez creada la suite, ejecutar `dart test test/recovery_test.dart -r expanded --chain-stack-traces` desde el adaptador. El conjunto completo debe incluir la regresión de A/B. Repetir la [paridad de núcleo](../002-nucleo-dart/paridad-dependencias/quickstart.md) y la matriz de [Storage](../../.github/workflows/storage.yml) en Linux y macOS al publicar la implementación.

## US1 · SC-001 y SC-004

1. Crear para cada ensayo una v1 independiente con el script congelado y los datos de QZ-12 de A/B. Registrar versión, catálogo, filas ordenadas por clave y revisiones. Dejar también un cambio confirmado en WAL con checkpoint automático desactivado y salida del proceso sin cerrar. Comprobar la presencia del WAL no vacío antes de abrir.
2. En los [cuatro puntos](data-model.md) ejecutar primero el caso con excepción controlada. Verificar error, acción, estado de copia y liberación de recursos. En C1 provocar también verificación fallida y un destino truncado preexistente. En C3 comprobar que realmente se ejecutó el script antes del fallo. En C4 comprobar que la actualización quedó confirmada.
3. Repetir cada punto con un hijo separado y terminación inmediata mediante códigos 71, 72, 73 y 74 respectivamente. Esperar el código exacto con tiempo máximo por hijo, finalizarlo si excede el límite y fallar la prueba. No aceptar un fallo de arranque como corte. No se usa una espera fija para sincronizar.
4. Antes de reintentar, inspeccionar en lectura la versión, catálogo, historial, claves, integridad y todas las filas. C1–C3 deben quedar en v1 y C4 en v2. Comprobar la copia v1 de C2–C4, incluido el cambio confirmado en WAL. Conservar todas las anteriores y descartar las parciales como opción de recuperación.
5. Abrir explícitamente dos veces, cerrando entre aperturas. Exigir una sola migración efectiva, copia adicional únicamente al migrar desde v1 y lector funcional. Descartar caché y comparar el envío, decisión, versión del borrador, consentimiento y contador de omisiones. En v2 comprobar también revisiones y estados de políticas tras un nuevo reinicio.

## US2 · SC-002

| Preparación independiente | Resultado tras dos aperturas |
| --- | --- |
| v3 y versión máxima positiva de 32 bits con dato centinela | Versión futura, sin escritor, copia ni migración. |
| v2 cerrada y luego cambio a v3 con centinela confirmado solo en WAL por un hijo | Se reconoce v3 antes de configurar el escritor. Siguen presentes versión y dato confirmado. |
| Versión 0, negativa, archivo vacío y archivo de formato inválido | Rechazo por versión desconocida o biblioteca inválida según lectura efectiva. No inicializar. |
| v1/v2 con catálogo alterado, historial incompleto, checksum falso o clave huérfana | Rechazo por biblioteca inválida. Sin copia nueva ni reparación. |
| v2 válida con selector desconocido | Apertura correcta. Lectura de metadatos conservada y evaluación bloqueada según B. |

Comparar contenido durable, versión, modo de diario, historial y catálogo antes y después. Para archivos cerrados estables comparar también bytes del principal. Para WAL pendiente capturar el principal y WAL existentes antes del primer intento y comprobar que se preservan los cambios confirmados. Medir por separado el bloqueo y auxiliares de coordinación. Instrumentar que no se llega al escritor en rechazos previos. Si se inyecta imposibilidad de determinar la versión en lectura, esperar conservación sin intentar escritura.

## US3 · SC-003 y SC-004

Comprobar la [tabla de acciones](contracts/apertura.md) con entradas de prueba. Incluir perfil y biblioteca equivocados, segundo propietario en otro proceso, ausencia del original aunque haya copias, fallo antes de reservar destino, dos fallos consecutivos, lector fallido y resultado de confirmación incierto. Comparar exclusivamente los campos permitidos. Verificar que ningún mensaje contiene el directorio temporal, datos, identificadores ni texto de excepción. Comprobar que el primer propietario continúa funcionando y que el siguiente puede abrir tras su salida.

## Evidencia de aceptación

Por escenario registrar sistema y arquitectura, commit, Dart, motor SQLite, comando, código de salida, punto alcanzado, estado anterior y posterior, duración, resultado y limitaciones. Anotar primero el fallo comprobado y luego la prueba satisfactoria. No guardar archivos de biblioteca, rutas personales ni datos privados. Los fallos de infraestructura se registran por separado. No cerrar #3 sin evidencia y revisión del paquete.
