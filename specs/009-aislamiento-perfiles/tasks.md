# Tareas · QUETZIA-005-B

Especificación y plan aprobados en 3dcb7da. Rutas relativas a packages/quetzia_storage salvo indicación.

## Fase 1 · Configuración
- [X] T001 Verificar #5, #3, #68, rama activa y pubspec.yaml con dependencias fijadas.

## Fase 2 · Preparación
- [X] T002 Probar revocación y respuestas obsoletas en test/profile_navigation_test.dart antes de implementar.

## Fase 3 · US1 · Cambio aislado (P1)
- [X] T003 [US1] Probar A → B → A, ocupación y cierre durante la transición en test/profile_navigation_test.dart (SC-001/002).
- [X] T004 [US1] Reservar cambio y retirar sesión en lib/src/profile_coordinator.dart (FR-001/002).
- [X] T005 [US1] Proteger almacén, políticas y despacho en lib/quetzia_storage.dart y lib/src/policy_repository.dart. Verificar entregas tardías y escrituras aceptadas (FR-003/007).

## Fase 4 · US2 · Reapertura sin red (P1)
- [X] T006 [P] [US2] Probar migración v4, cortes y versiones futuras en test/migration_test.dart y test/recovery_test.dart (SC-005).
- [X] T007 [US2] Migrar navigation_state con slot, block_id, source_revision y revision_id en lib/src/schema_v5.dart y lib/src/migrations.dart (FR-004).
- [X] T008 [US2] Probar visitas, reintentos y dos arranques en test/profile_navigation_test.dart (SC-003/005).
- [X] T009 [US2] Guardar la posición con el escritor y los recibos de #4 en lib/src/navigation_repository.dart (FR-004/006).

## Fase 5 · US3 · Permisos (P1)
- [X] T010 [US3] Probar permisos retirados, cambios de material y candidatos ajenos en test/profile_navigation_test.dart (SC-004).
- [X] T011 [US3] Validar la oferta y la apertura en lib/src/navigation_repository.dart y lib/src/profile_coordinator.dart (FR-002/005/006/007).

## Fase 6 · Verificación
- [ ] T012 Ejecutar regresión Windows y registrar resultados en specs/009-aislamiento-perfiles/evidence.md.
- [ ] T013 Verificar Ubuntu y macOS sobre la revisión publicada.
- [ ] T014 Validar arranque, permisos, foco y ausencia de solicitudes externas con aplicación y contenido integrados según quickstart.md.

## Dependencias y ejecución
Preparación → cambio → migración y posición → autorización → regresión. El caso de migración v4 se puede preparar en paralelo con las pruebas de cambio. Para cada historia reproducir primero el fallo y contrastar el escenario independiente de spec.md.
