# QUETZIA-006-A · Tareas del prototipo

[Plan aprobado](plan.md) · [Guía Q1–Q6](quickstart.md) · [Modelo](data-model.md) · [Contrato](contracts/navegacion.md). Rutas relativas a `apps/quetzia_desktop/` salvo las de Spec Kit.

## 1. Preparación
- [X] T001 Crear el proyecto Flutter de escritorio en pubspec.yaml y fijar pubspec.lock con los paquetes locales de #5.

## 2. Base de las historias
- [X] T002 Establecer en test/session_test.dart una raíz temporal, permisos controlables y un catálogo de dos bloques con reloj fijo.

## 3. US1 · P1 · Primer recorrido sin conexión
- [X] T003 [US1] Reproducir Q1 en test/session_test.dart, incluida confirmación repetida y alta recuperable (FR-001).
- [X] T004 [US1] Componer en lib/navigation/session.dart la apertura y entrada local del modelo, el catálogo sintético y los errores de alta (FR-001/002).
- [X] T005 [US1] Probar en test/window_test.dart y ofrecer en lib/presentation/welcome.dart y lib/presentation/window.dart Bienvenida, curso, ruta de ejemplo y lectura sin plan (Q1, FR-001/002).

## 4. US2 · P1 · Lectura y retorno
- [X] T006 [P] [US2] Probar en test/session_test.dart la visita, dos reaperturas, revocación, espera y reintento de Q3/Q6 (FR-004/007).
- [X] T007 [P] [US2] Probar en test/window_test.dart las rutas, el retorno y los estados visibles del modelo en Q2/Q6 (FR-003/006).
- [X] T008 [US2] Implementar visita y oferta revalidadas en lib/navigation/session.dart según data-model.md y contratos de #5.
- [X] T009 [US2] Implementar en lib/presentation/window.dart menú adaptable, siete destinos, explicación y detalle con retorno y foco.

## 5. US3 · P1 · Temas y aislamiento
- [X] T010 [US3] Probar en test/window_test.dart y test/session_test.dart Sistema, Claro, Oscuro y descarte de respuestas antiguas (Q4/Q5, FR-005/006/007).
- [X] T011 [US3] Implementar preferencias de ejemplo del modelo por perfil y limpieza de apertura en lib/navigation/session.dart.
- [X] T012 [US3] Aplicar la variante 04 y estados accesibles en lib/presentation/theme.dart y lib/presentation/window.dart.

## 6. Verificación
- [ ] T013 Ejecutar análisis, formato, cobertura, validación de Spec Kit y pruebas. Registrar evidencia en specs/010-navegacion-temas/evidence.md.
- [ ] T014 Verificar el recorrido de integration_test/qz10_test.dart en el host de desarrollo y documentar el resultado en specs/010-navegacion-temas/evidence.md.
- [ ] T015 Registrar revisión humana de QZ-10 con lector real en specs/010-navegacion-temas/evidence.md.

## Orden y entrega

T001 → T002 → US1 (primer bloque local) → US2 → US3 → verificación. Escribir las pruebas antes de cada comportamiento. T006 y T007 pueden prepararse por separado tras US1. La aceptación integrada de #5 y la matriz de B/C siguen fuera del prototipo.
