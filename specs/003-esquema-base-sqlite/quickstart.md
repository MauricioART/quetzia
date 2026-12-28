# Guía de verificación propuesta · QUETZIA-003-A

Estas pruebas se ejecutarán al implementar el [adaptador](contracts/local-storage.md). Requieren archivos SQLite reales en un directorio temporal nuevo, reloj fijo y datos sintéticos. Registrar sistema, SDK, versión del motor, revisión Git, comando y resultado de cada ejecución.

## Recuperar la sesión · US2 / SC-002

1. Preparar dos intentos del mismo alumno. Confirmar el primero con un único envío y una decisión. Guardar en el segundo un borrador de versión 2. Registrar una concesión de consentimiento seguida de su revocación y una ventana omitida.
2. Consultar y guardar los identificadores, revisiones, referencias privadas, fechas y valores. La decisión vigente de consentimiento debe ser la revocación. El número de omisiones debe ser uno.
3. Descartar la caché y repetir la consulta. Cerrar el proceso, iniciar otro y reabrir el archivo. Comparar ambos resultados con el inicial.
4. Comprobar directamente las filas durables. Deben coincidir con el estado anterior a la purga, incluido el único envío. Confirmar que la lectura de reconstrucción funciona con la conexión de solo lectura.
5. Intentar registrar dos veces la misma ventana. Debe mantenerse una omisión. Intentar guardar otro borrador en el intento enviado. Debe fallar y conservarse el envío.

## Integridad y aislamiento · US1 / SC-001

- Crear dos bibliotecas con perfiles distintos y los mismos identificadores de prueba para los intentos. Guardar valores distintos, cerrar y reabrir. Comprobar las referencias de cada biblioteca y rechazar la apertura con el perfil equivocado.
- Comparar table_info, foreign_key_list, index_list e index_info con el [diccionario](data-model.md). Comprobar una sola versión inicial, foreign_key_check vacío e integrity_check igual a ok.
- Probar un borrador huérfano, una versión cero y el borrado de un intento con envío. Cada operación debe fallar sin cambiar los datos.

## Concurrencia · US3 / SC-003

- Abrir dos solicitudes de actualización con la misma revisión esperada. Verificar una aceptación, un REVISION_CONFLICT y un solo incremento de versión.
- Pausar una escritura antes de confirmar mediante una barrera controlada. Un lector independiente ve la versión anterior. Después de confirmar, una nueva transacción ve la siguiente.
- Comprobar WAL, sincronización y FKs. Intentar abrir desde otro proceso y verificar el rechazo mientras el primero conserva el bloqueo. Reintentar después del cierre y tras una terminación inesperada del propietario.
- Mantener una transacción de escritura externa con una conexión de prueba. Comprobar el fallo recuperable al alcanzar el límite y ausencia de cambios parciales. Liberar la transacción y repetir la solicitud.

## Ejecución y regresión · SC-004

Desde la raíz ejecutar `python scripts/validate.py`. Cuando exista el manifiesto del adaptador, ejecutar en su directorio `dart pub get`, `dart format --output=none --set-exit-if-changed .`, `dart analyze --fatal-infos` y `dart test -p vm`. Para el núcleo, repetir la [guía de paridad](../002-nucleo-dart/paridad-dependencias/quickstart.md) y contrastar el árbol de producción con QUETZIA-002.
