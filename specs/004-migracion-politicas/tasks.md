# Tareas · QUETZIA-003-B

Aprobación del solicitante registrada en la sesión. Rutas de código relativas a packages/quetzia_storage.

## Preparación
- [x] T001 Registrar aprobación, verificar dependencias y resolver el lockfile. Conservar las referencias del [plan](plan.md).

## US1 · Actualizar biblioteca, P1
- [x] T002 [US1] Escribir y ejecutar test/migration_test.dart con fixture real v1 congelado, copia y conservación de filas (FR-001/003; SC-001/002/004).
- [x] T003 [US1] Congelar lib/src/schema_v1.dart y checksum, implementar lib/src/migrations.dart y conectar la apertura en lib/quetzia_storage.dart. Validar schema_migration.version/checksum y user_version del [modelo](data-model.md#evolución-de-v1-a-v2).
- [x] T004 [US1] Probar reintento, ámbito erróneo, checksums, copia imposible y catálogo nuevo igual al migrado. Mantener datos de agenda (FR-002).

## US2 · Preservar selector, P1
- [x] T005 [US2] Escribir test/policy_metadata_test.dart para selectores declarados y correspondencias exactas sintéticas (FR-004/005; SC-003/004).
- [x] T006 [US2] Implementar DTOs y resolución en lib/src/policy_metadata.dart y lib/src/policy_repository.dart. Aplicar PK, FK, opcionales, estados, JSON y versiones positivas de [me_policy_revision](data-model.md#me_policy_revision) y [me_selector_resolution](data-model.md#me_selector_resolution). Validar identidad y procedencia del [registro](data-model.md#registro-autorizado-y-conservación).

## US3 · Configuración pendiente, P1
- [x] T007 [US3] Probar ausencia, formato desconocido, versión desconocida, contradicción, permiso, límites y rollback del lote en test/policy_metadata_test.dart (FR-006/008).
- [x] T008 [US3] Exponer puertos tipados, preservar fuente y devolver estados y errores del [contrato](contracts/policy-migration.md) (SC-003).

## Verificación
- [x] T009 Ejecutar regresión de A, análisis, formato, cobertura, paridad del núcleo y scripts/validate.py. Registrar resultados en evidence.md (FR-007/008; SC-005).

## Orden y paralelismo

T001 precede T002–T004. US2 y US3 comparten modelo y repositorio y se implementan secuencialmente después de US1. T009 depende de todas. Las pruebas aisladas de metadatos y migración pueden ejecutarse juntas, usando directorios separados. No hay trabajo de código delegado.

## Fase final · Convergencia

- [ ] T010 Publicar cuando el solicitante autorice y verificar las 27 pruebas de B en Linux y macOS mediante .github/workflows/storage.yml. Registrar los enlaces en evidence.md para completar SC-005. La implementación local y su regresión están verificadas.
