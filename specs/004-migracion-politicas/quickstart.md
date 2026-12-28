# Validación prevista · QUETZIA-003-B

Usar Dart 3.14.4 y el lockfile integrado del adaptador. Las pruebas utilizan SQLite real en temporales y referencias sintéticas. La [evidencia local](evidence.md) registra su ejecución. La evidencia incluye los resultados de CI en Linux y macOS.

## US1 · Migración real de A

Crear v1 usando el DDL histórico de A, con sus ocho tablas, dos intentos, envío, decisión, borrador, consentimiento revocado y omisión. Guardar contenido, IDs y revisiones. Abrir mediante la nueva aplicación, validar copia v1, versión v2, historial y las ocho tablas originales. Reabrir y comprobar ausencia de duplicados. Comparar la biblioteca nueva v2 con el catálogo migrado. Probar alcance equivocado y copia imposible antes de cambiar esquema.

## US2 y US3 · Políticas

En el modelo v2, usar lotes sintéticos que cubran selector explícito 2.0, explícito 2.1, v1 explícito, ausencia con entrada exacta autorizada 2.0, ausencia sin correspondencia, selector desconocido y formato desconocido. Comprobar valores originales y resultados de consulta. Repetir cada lote y volver a abrir.

Cambiar un revision_id, policy_id o kind de una correspondencia. Debe quedar pendiente o rechazarse por conflicto según corresponda, sin inferir la relación. Probar selector explícito contradictorio, contenido cambiado con el mismo ID y límites de lote/payload. Verificar rollback del lote completo, incluida su primera fila válida. Una consulta inexistente no agrega filas.

## Ejecución propuesta

En packages/quetzia_storage ejecutar dart pub get --offline --enforce-lockfile, dart format --output=none --set-exit-if-changed lib test, dart analyze --fatal-infos y dart test -r expanded --coverage=coverage. La caché debe contener las dependencias y biblioteca nativa usadas.

En la raíz ejecutar python scripts/validate.py. Repetir la [paridad de QUETZIA-002](../002-nucleo-dart/paridad-dependencias/quickstart.md). Ejecutar las pruebas de archivo y bloqueo en Linux y macOS con el workflow Storage cuando se publique la implementación.

Registrar revisión Git, plataforma, motor SQLite, comandos, códigos de salida y comparación de registros en evidence.md.
