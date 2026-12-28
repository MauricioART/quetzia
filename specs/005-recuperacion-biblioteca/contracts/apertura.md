# Contrato de apertura y recuperación · QUETZIA-003-C

## Interfaz

Se conserva `LibraryStore.open` y su resultado `Future<Result<LibraryStore>>`. La solicitud incluye directorio, perfil, biblioteca, alumno, actor y reloj autorizados. Se mantienen `busyTimeoutMs` y `create`. Para recuperar se invoca de nuevo con `create=false`. No hay una orden que acepte la ruta de una copia ni se cambian los puertos de estudio y políticas.

- **Éxito.** `Ok` entrega la biblioteca validada con un único escritor y lector configurado. `migrationBackup` mantiene la referencia relativa de B si este intento migró v1. En la reapertura de v2 vale null.
- **Fallo de almacenamiento.** `Err` con `STORAGE_ERROR` y mensaje genérico. Se mantienen `details.reason` y `details.retryable`. Se añade `details.action` para que la aplicación pueda ofrecer el siguiente paso. Los tres campos son obligatorios para errores de almacenamiento de apertura existente. Ningún fallo entrega puertos.
- **Errores de entrada o de ámbito.** Mantener `INVALID_INPUT` para espera fuera de rango, `INVALID_STATE` al intentar crear sobre una biblioteca y `INCOMPATIBLE_CONTEXT` cuando un archivo compatible pertenece a otro perfil o biblioteca. Corregir la solicitud o elegir el ámbito autorizado. No revelar identificadores ni copias.

## Acciones propuestas para una biblioteca existente

| Condición | reason | action | retryable | Indicación para la persona |
| --- | --- | --- | --- | --- |
| Otra instancia o espera agotada | `in_use` o `busy` | `wait` | true | Espera a que termine la otra operación y vuelve a abrir. |
| Versión superior a 2 | `future_schema` | `use_compatible_app` | false | Abre la biblioteca con una versión compatible de la aplicación. |
| Versión cero o negativa | `unknown_schema` | `preserve` | false | Conserva los archivos para revisar su formato. |
| Archivo ilegible por formato, catálogo, historial, claves o integridad inválidos | `invalid_library` | `preserve` | false | Conserva la biblioteca y sus copias para revisión. |
| Falta el original o su directorio | `missing` o `directory` | `preserve` | false | Comprueba la ubicación de la biblioteca antes de continuar. |
| Fallo al crear o verificar la copia | `backup_failed` | `retry_open` | true | Comprueba el espacio y los permisos antes de volver a abrir. |
| Migración fallida con reversión confirmada | `migration_failed` | `retry_open` | true | Corrige la causa y vuelve a abrir. Conserva la copia previa. |
| Fallo al preparar el lector después de confirmar | `reader_failed` | `retry_open` | true | Vuelve a abrir la biblioteca actualizada. |
| Estado indeterminado, recuperación que exige escritura previa o reversión incierta | `recovery_required` | `preserve` | false | Conserva todos los archivos y solicita revisión. |
| Otro error conocido del entorno o configuración | `filesystem`, `sqlite` o `configuration` | `preserve` | false | Revisa el almacenamiento antes de continuar. |

`retryable` autoriza ofrecer un nuevo intento explícito una vez corregida la causa. No ordena repetir de inmediato. Una acción desconocida debe interpretarse como conservación. La incertidumbre sobre integridad o confirmación tiene prioridad sobre un fallo transitorio. Para archivos compatibles se comprueba el ámbito antes de iniciar la copia. La versión futura se rechaza sin inspeccionar registros privados. El rechazo de un selector desconocido se mantiene separado según el [contrato de B](../../004-migracion-politicas/contracts/policy-migration.md).

## Copia y privacidad

Después de reservar un destino en el ámbito validado, mantener `details.backup` con el nombre relativo generado por el adaptador y `details.backupVerified` como booleano. Ambos campos se omiten juntos antes de asignar destino. El valor false significa destino sin verificar, incluso si todavía no existe el archivo. Solo true acredita verificación en ese intento. Un corte de proceso no devuelve campos. No elegir una copia al reiniciar ni interpretar ese nombre como orden de apertura.

El texto mostrado no incluye la referencia, rutas, SQL, mensajes del motor, nombres de perfil ni contenido. La aplicación traduce la acción de forma local. No registrar el mapa completo ni copiarlo a telemetría.
