# Tareas · QUETZIA-005-A · Perfil local y biblioteca inicial

El solicitante aprobó la [especificación](spec.md) y el [plan](plan.md) de b697a0d. Rutas relativas a packages/quetzia_storage salvo indicación contraria.

## Fase 1 · Preparación

- [X] T001 Confirmar #5, dependencia #3, rama, .specify/feature.json y pubspec.yaml.

## Fase 2 · Protección de archivos

- [X] T002 Reproducir el fallo de lector tras confirmar en test/profile_registry_test.dart (FR-004).
- [X] T003 Proteger la creación y diferir el despacho provisional en lib/quetzia_storage.dart (SC-003).

## Fase 3 · US1 P1 · Alta local

Crear un par vacío o instalado y recuperar el mismo recibo tras reintentos.

- [X] T004 [US1] Probar alta, verificación de fuente y concurrencia en test/profile_registry_test.dart (SC-001/002).
- [X] T005 [P] [US1] Resolver raíz y protección contra enlaces en lib/src/library_paths.dart (FR-001/007).
- [X] T006 [P] [US1] Crear lib/src/profile_registry.dart según [data-model.md](data-model.md) para profile.profile_id, profile.display_name, profile.learner_id, profile.actor_id, profile.state, library.library_id, library.profile_id, library.state, library.source, enrollment.operation_id, enrollment.stage_id, enrollment.phase, enrollment.request y selection.profile_id, selection.library_id (FR-001/003).
- [X] T007 [US1] Integrar alta, catálogo y contenido inicial en lib/src/profile_coordinator.dart (FR-001/002/003).

## Fase 4 · US2 P1 · Recuperación

Interrumpir el alta y verificar dos reinicios sin pérdida ni duplicados.

- [X] T008 [P] [US2] Simular cortes en test/profile_probe.dart y test/profile_lifecycle_test.dart (SC-003).
- [X] T009 [US2] Reconciliar preparación y destino en lib/src/profile_coordinator.dart y lib/src/library_paths.dart (FR-004/007).

## Fase 5 · US3 P1 · Selección y reapertura

Comprobar el par recordado y la exclusión entre procesos.

- [X] T010 [P] [US3] Probar perfiles homónimos, revocación, errores y dos procesos en test/profile_lifecycle_test.dart (SC-004/005).
- [X] T011 [US3] Activar sesión, preferencia, cierre y permisos en lib/src/profile_coordinator.dart (FR-005/006/007).

## Fase 6 · Regresión

- [X] T012 Medir y verificar regresión local y registrar resultados en specs/008-perfil-local/evidence.md.
- [ ] T013 Verificar matriz de hosts y composición con contenido distribuido según specs/008-perfil-local/quickstart.md.

## Orden y paralelismo

Preparación → protección → US1 → US2 → US3 → regresión. Reproducir el fallo de cada historia antes de completarla. T005 y T006 pueden avanzar en paralelo. En US2 el proceso de corte y los escenarios del padre se pueden preparar por separado. En US3 los escenarios de selección y el competidor se pueden preparar en paralelo. La primera entrega usable es el alta de US1.

## Phase 7: Convergence

- [ ] T014 Instrumentar en la aplicación de escritorio integrada el alta vacía y el alta con contenido local. Registrar en specs/008-perfil-local/evidence.md las acciones de entrada y comprobar cero conexiones salientes y cero solicitudes de credenciales en ambos recorridos según SC-001 (partial).
