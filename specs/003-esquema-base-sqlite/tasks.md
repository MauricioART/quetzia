# QUETZIA-003-A · Tareas

Seguir el orden indicado en packages/quetzia_storage.

## Preparación
- [x] T001 Resolver pubspec.yaml y comprobar el límite de dependencias (FR-005).
- [x] T002 Preparar test/storage_test.dart en disco con datos sintéticos y comprobar los fallos iniciales (FR-006).

## US1 · Integridad
- [x] T003 [US1] Probar catálogo, reapertura y aislamiento en test/storage_test.dart (SC-001).
- [x] T004 [US1] Crear las ocho tablas con claves, índices y CHECK del [modelo](data-model.md) en lib/src/schema.dart y validar ámbito en lib/quetzia_storage.dart (FR-001/002).

## US2 · Continuidad
- [x] T005 [US2] Probar QZ-12, permisos, revisiones y envío único en test/storage_test.dart (SC-002).
- [x] T006 [US2] Implementar los [puertos](contracts/local-storage.md), el borrador versionado y la caché en lib/quetzia_storage.dart (FR-003).

## US3 · Concurrencia
- [x] T007 [US3] Probar exclusión, visibilidad y contención en test/storage_test.dart (SC-003).
- [x] T008 [US3] Serializar escrituras, configurar WAL y acotar espera en lib/quetzia_storage.dart (FR-004).

## Verificación
- [x] T009 Ejecutar la [guía](quickstart.md) y registrar evidencia en [evidence.md](evidence.md) (SC-004, FR-005/006).
