# Tareas · QUETZIA-003-C

El solicitante aprobó [especificación](spec.md) y [plan](plan.md) en 8e9cc88 y autorizó continuar con la implementación. Rutas de código relativas a packages/quetzia_storage.

## Preparación
- [X] T001 Confirmar rama, #2, coordinación de #3 y dependencias de pubspec.lock. Registrar en evidence.md.

## Base común
- [X] T002 Preparar en test/recovery_test.dart el ensayo aislado de dos aperturas sobre datos sintéticos de test/migration_test.dart y verificar rechazo inicial.

## US2 · Admisión P1
- [X] T003 [US2] Escribir los rechazos de FR-001 y control de políticas FR-004 en test/recovery_test.dart y test/recovery_probe.dart, incluido el WAL futuro. Exigir SC-002.
- [X] T004 [US2] Implementar sonda de lectura y revalidación en lib/quetzia_storage.dart y lib/src/migrations.dart según [Biblioteca existente, identidad, versión efectiva, catálogo, historial y datos confirmados](data-model.md#entidades-y-relaciones). Contrastar con los casos de T003.

## US1 · Reapertura P1
- [X] T005 [US1] Probar primero las cuatro interrupciones y excepciones, copia parcial, QZ-12 y reaperturas de SC-001 en test/recovery_probe.dart y test/recovery_test.dart (FR-002, FR-003, FR-004).
- [X] T006 [US1] Conectar puntos internos y estados de migración en lib/src/recovery.dart, lib/src/migrations.dart y lib/quetzia_storage.dart según [Copia previa, referencia relativa y verificación](data-model.md#entidades-y-relaciones) y [transiciones](data-model.md#transiciones-y-estado-duradero). Verificar T005.

## US3 · Siguiente paso P2
- [X] T007 [US3] Cubrir en test/recovery_test.dart y test/recovery_probe.dart los errores del contrato, incertidumbre, acceso ajeno y contención (SC-003 y SC-004).
- [X] T008 [US3] Aplicar [Diagnóstico, motivo, acción, reintento, referencia y verificación](data-model.md#entidades-y-relaciones) e [Intento de apertura, reserva, bloqueo, fase, versión, ámbito y estado de copia](data-model.md#entidades-y-relaciones) en lib/src/recovery.dart y lib/quetzia_storage.dart. Verificar FR-005, FR-006 y FR-007 según el [contrato](contracts/apertura.md).

## Evidencia
- [X] T009 Ejecutar quickstart.md en Windows, regresión de núcleo, formato, análisis y gobernanza. Documentar resultados y revisión en evidence.md.
- [X] T010 Tras autorizar publicación, verificar la matriz de .github/workflows/storage.yml y enlazar resultados de Linux y macOS en evidence.md.

## Orden y estrategia

Seguir T001–T010 en orden por los archivos compartidos. Cada historia prueba primero el comportamiento que falta y se verifica con su suite aislada. Tras T008 se pueden ejecutar en paralelo pruebas del núcleo y del adaptador. El primer incremento protege archivos incompatibles. Ninguna tarea autoriza cerrar #3.
