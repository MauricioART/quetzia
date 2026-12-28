# Tareas de QUETZIA-001-B

[Especificación](spec.md) · [Plan](plan.md) · [Issue #1](https://github.com/MauricioART/quetzia/issues/1)
**Responsable** MauricioART · **Estimación de la tarjeta** 8–16 h

## Preparación

- [x] T001 Verificar estado, dependencias, cierre de A y responsable con `issue-context`. Registrar la rama de B en GitHub y preparar el worktree desde `main`.
- [x] T002 Preparar la especificación, la matriz con evidencia de A y el ADR propuesto. Registrar alcance y límites de la evidencia.

## US1 · Custodia de credenciales y modo independiente

- [ ] T003 [US1] Ejecutar el ciclo de cuenta y perfil de [quickstart.md](quickstart.md#custodia-y-modo-independiente) en Windows, macOS y Ubuntu. Describir las diferencias de reinstalación y almacenamiento no disponible (FR-001, FR-004; SC-001, SC-003).

## US2 · Intercambio de revisión

- [ ] T004 [US2] Verificar disponibilidad, licencia y empaquetado del binding y biblioteca mantenida en los tres destinos. Presentar versión candidata y formato a MauricioART antes de fijarlos (FR-002; SC-002, SC-004).
- [x] T005 [US2] Verificar en el prototipo las nueve rutas de revisión con identidades sintéticas, incluidos destinatario, alteración, revocación, vencimiento y reimportación. [Resultados](research.md#github-actions-y-comprobación-cruzada-en-windows) (FR-002, FR-004; SC-002).

## US3 · Restauración

- [x] T006 [US3] Comprobar en Windows con SQLite 3.55.0 que la instantánea conserva una revisión y un borrador confirmados con WAL activo, que abre íntegra y no recibe ediciones posteriores. [Resultado](research.md#restauración-segura-y-alcance-del-ensayo) (FR-003; SC-003).
- [x] T007 [US3] Verificar con copias de prueba las nueve rutas de restauración, incluidos destino limpio, versión futura, perfil ajeno, interrupción y revalidación de permisos. Registrar el comportamiento previsto tras perder credenciales. [Resultados](research.md#github-actions-y-comprobación-cruzada-en-windows) (FR-003, FR-004; SC-002, SC-003).

## Avance de las pruebas

- T003 verificó el aislamiento entre cuentas del SO en Windows con DPAPI, Ubuntu con Secret Service y macOS con Keychain. La prueba de aislamiento entre perfiles dentro de una misma cuenta del SO queda pendiente en [QUETZIA-006-B](https://github.com/MauricioART/quetzia/issues/6). Las condiciones de almacén bloqueado o ausente siguen pendientes en el producto. [Resultado de Windows y seguimiento](research.md#t003--aislamiento-entre-cuentas-de-windows-y-perfiles-de-quetzia)
- T004 verificó el binding de ensayo PyNaCl 1.6.2 en Windows, macOS y Ubuntu. La verificación del binding de producto y el empaquetado Flutter siguen pendientes.
- T005 y T007 pasaron las nueve rutas del prototipo. El reintento selectivo verificó las tres rutas con macOS como destino. [Resultados](research.md#ejecución-de-las-pruebas-de-b)

## Aceptación

- [ ] T008 Revisar con MauricioART las referencias de diseño, la evidencia por plataforma y los pendientes de implementación. El ADR 0002 quedó aceptado. Registrar el resto de la aceptación y asignar las pruebas de producto a sus incrementos de implementación (FR-005; SC-004).

T003, T004 y el ensayo de instantánea son independientes. T005 requiere una opción de protección y un prototipo autorizado. T007 requiere formato de copia y prototipo de restauración. Los casos que dependan de implementación se transfieren con su estado y evidencia al paquete correspondiente.
