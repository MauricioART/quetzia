# Investigación · QUETZIA-003-C

**Base** [main en 88e7ec5](https://github.com/MauricioART/quetzia/tree/88e7ec5/packages/quetzia_storage) · 2026-12-28 · [Coordinación](https://github.com/MauricioART/quetzia/issues/3#issuecomment-8156382938)

## Versión efectiva antes de escribir

**Observación.** [LibraryStore.open](../../packages/quetzia_storage/lib/quetzia_storage.dart) ya valida antes de configurar WAL, pero abre en lectura y escritura. [validateSchema](../../packages/quetzia_storage/lib/src/migrations.dart) agrupa las versiones fuera de rango en un error que acaba como configuración genérica.

**Decisión.** Conservar reserva y bloqueo exclusivo. Para archivos existentes consultar primero [user_version](https://www.sqlite.org/pragma.html#pragma_user_version) mediante SQLite en solo lectura y distinguir versión futura, desconocida y estructura inválida. Validar el archivo compatible y su ámbito. Revalidar al pasar al escritor, sin soltar el bloqueo. Si el motor exige escritura para determinar el estado, detenerse para revisión. [Código SQLITE_READONLY_RECOVERY](https://www.sqlite.org/rescode.html#readonly_recovery).

**Fundamento y alternativas.** Una cabecera leída a mano puede omitir una confirmación que sigue en [WAL](https://www.sqlite.org/wal.html#the_wal_file). Abrir directamente el escritor expone el archivo a operaciones de mantenimiento antes del rechazo. Se descartan la apertura forzada como inmutable y la separación de archivos. [SQLite en solo lectura](https://www.sqlite.org/wal.html#read_only_databases) puede mantener auxiliares. La protección cubre el contenido persistente, el esquema y el historial. El archivo de bloqueo y la memoria compartida son mecanismos de coordinación. El alcance es el escritorio local con instancias que respetan el bloqueo de A.

## Qué se recupera

**Decisión.** La fuente de verdad en cada reinicio es la biblioteca original junto con su WAL. Una v1 íntegra admite un nuevo intento con copia nueva. Una v2 íntegra se abre directamente. Si no se puede demostrar ninguna de las dos, conservar y detener. Separar el resultado de la apertura de la verificación de la copia.

**Fundamento y alternativas.** Las referencias locales de Almacenamiento y QZ-12 exigen copia consistente antes de migrar y preservación de trabajo. [VACUUM INTO](https://www.sqlite.org/lang_vacuum.html#vacuum_with_an_into_clause) puede dejar un destino incompleto tras un corte. El nombre o fecha de una copia no acreditan integridad. Restaurar la última automáticamente podría perder cambios posteriores o reactivar permisos antiguos. Se descarta también un segundo diario de recuperación. El historial, catálogo y versión ya participan en la misma transacción. El [ADR 0002](../../docs/adr/0002-credenciales-y-portabilidad.md) orienta la restauración completa de QUETZIA-049. C no cambia la biblioteca activa.

## Fallo capturado y terminación del proceso

**Observación.** En [migration_test.dart](../../packages/quetzia_storage/test/migration_test.dart) el reloj falla al evaluar el argumento de la migración, antes de ejecutar el script. [probe.dart](../../packages/quetzia_storage/test/probe.dart) ya prueba otra instancia y salida abrupta tras abrir.

**Decisión.** Inyectar cuatro señales síncronas internas en la apertura real. Aislar el observador por prueba mediante [runZoned](https://api.dart.dev/dart-async/runZoned.html) con clave privada, inactivo por defecto. Lanzar un fallo controlado para comprobar limpieza y, en ejecuciones separadas, usar [exit](https://api.dart.dev/dart-io/exit.html) únicamente en el proceso hijo para saltar los bloques de limpieza. Cada salida tiene código identificable.

**Fundamento y alternativas.** Un temporizador puede interrumpir el arranque del hijo y dar un falso positivo. Una excepción por sí sola ejecuta la limpieza. No añadir banderas públicas, variables de entorno de producción ni un motor simulado. El primer punto ocurre antes de copiar. Se complementa con un destino truncado sintético. Estos ensayos no reproducen una avería de disco ni un corte dentro del motor.

## Dependencias y comprobaciones de partida

Se conserva el [manifiesto](../../packages/quetzia_storage/pubspec.yaml) y el lockfile. En Windows x64, Dart 3.14.4 y SQLite 3.55.0, sobre 88e7ec5, pasaron las 27 pruebas de A/B con `dart test -r expanded --chain-stack-traces` y las seis de gobernanza con `python scripts/validate.py`. La resolución local con `dart pub get --offline --enforce-lockfile` funcionó. El primer arranque del nuevo directorio necesitó descargar el binario fijado de SQLite después de un fallo de DNS en el entorno restringido. Las pruebas de C se diseñan en la [guía de validación](quickstart.md) y aún no se han ejecutado.
