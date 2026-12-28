# Plan técnico · QUETZIA-003-B

**Estado** Propuesto para aprobación humana según la constitución.
[Especificación](spec.md) · [Modelo](data-model.md) · [Contrato](contracts/policy-migration.md) · [Pruebas](quickstart.md).

## Arquitectura

El cambio reside en packages/quetzia_storage. Mantener el DDL y checksum de v1 inmutables en un archivo de esquema histórico. Introducir un paso numerado v1→v2 y una versión actual compartida por creación, apertura y conexión Drift. El dominio y las dependencias de QUETZIA-002 se conservan.

La biblioteca nueva crea el catálogo inicial y aplica el mismo paso v2 en una transacción inicial, sin copia previa porque no tiene datos existentes. El historial registra las dos versiones con sus checksums, fecha UTC y app_version. La biblioteca existente valida perfil, biblioteca, user_version, historial y catálogo antes de migrar.

## Migración del archivo

1. Reservar la ruta y mantener el bloqueo de instancia de A. Rechazar un esquema sin ruta soportada antes de escribir.
2. Comprobar la huella histórica v1, integridad y FKs. Cerrar cualquier lector durante el cambio.
3. Crear una ruta nueva de copia previa junto a la biblioteca mediante reserva exclusiva del directorio de copia. Ejecutar VACUUM INTO desde el ejecutor Drift, fuera de transacción. Conservar el archivo original en su ruta. Verificar copia, ámbito y versión v1.
4. Aplicar DDL v2, insertar historial y cambiar user_version dentro de una transacción. Validar FKs e integridad antes del commit.
5. Abrir el lector v2 y devolver la biblioteca y la referencia a la copia creada. Ante fallo, revertir la transacción activa, conservar copia y cerrar recursos con error recuperable.
6. Reabrir v2 valida ambos checksums y no vuelve a migrar. C desarrollará la experiencia de recuperación y la matriz de fallos.

## Metadatos de políticas

La adaptación recibe un lote tipado del propietario autorizado con sus revisiones originales. Cada revisión explícita se conserva. Solo una correspondencia de revisión exacta del registro aprobado permite completar un selector ausente en la tabla de resolución. El selector original sigue ausente en el registro fuente. La adaptación no ejecuta algoritmos de Mastery.

El registro autorizado reside en código versionado, empieza vacío y solo las pruebas inyectan correspondencias sintéticas. Una nueva correspondencia real requiere evidencia y revisión. Los registros desconocidos permanecen consultables con estado pendiente o sin soporte.

## Archivos y fases previstas

- src/schema_v1.dart, src/migrations.dart y lib/quetzia_storage.dart para versión, copia y ruta de apertura.
- src/policy_metadata.dart y contratos Dart exportados por el adaptador para tipos, validación y resolución.
- test/migration_test.dart para archivo v1 real y test/policy_metadata_test.dart para la matriz de resoluciones.
- Reutilizar test/probe.dart y storage_test.dart para el bloqueo y la regresión de A.
- Actualizar .github/workflows/storage.yml solo si las pruebas requieren cambios de ejecución. Sus rutas actuales ya incluyen el paquete.

Después de aprobar este diseño, generar tasks.md con las pruebas en rojo, revisar trazabilidad mediante speckit-analyze e implementar por historia. Registrar evidencia y pendientes. Publicar el incremento cuando el solicitante lo autorice.

## Control constitucional

Se preserva identidad, procedencia, historial y compatibilidad del esquema publicado. La copia previa y la transacción protegen los datos durante la evolución. Las nuevas relaciones tienen FKs y estados comprobables. No se introduce dependencia externa nueva. La aprobación humana de esta especificación y plan sigue pendiente. Los resultados del análisis de código respaldan el diseño, las pruebas funcionales de B se ejecutarán en implementación.
