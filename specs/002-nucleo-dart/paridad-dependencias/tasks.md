# Tareas · QUETZIA-002-B

**Coordinación** [Issue #2, sesión B y responsable MauricioART](https://github.com/MauricioART/quetzia/issues/2#issuecomment-8142779816).

## Preparación

- [x] T001 Verificar QUETZIA-001 y el PR de QUETZIA-002-A en GitHub, confirmar `main`, coordinar la tarjeta y crear la rama independiente. FR-004.
- [ ] T002 Resolver ambos manifiestos con Dart 3.14.4 y comprobar el lockfile del núcleo. FR-003.

## Verificación

- [ ] T003 [US1] Agregar `packages/quetzia_core/test/operation_parity_test.dart` con operandos grandes, frontera inclusiva y página con desempates de tiempo, secuencia e ID frente a entradas permutadas. FR-001, FR-002.
- [ ] T004 [US1] Ejecutar la misma suite en VM y Chrome y verificar identidad de nombres, conteo y resultados. FR-001, FR-002, FR-004.
- [ ] T005 [US2] Registrar los dos árboles de producción resueltos y revisar directivas, firmas y clasificación de dependencias de prueba. FR-003.
- [ ] T006 [US2] Ejecutar formato, análisis y gobernanza, documentar resultados en `evidence.md` y verificar que el issue #2 continúa abierto. FR-004.
