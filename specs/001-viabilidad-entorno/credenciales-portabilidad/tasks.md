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
- [ ] T005 [US2] Sobre un prototipo autorizado, ejecutar las nueve rutas de revisión de la [matriz](research.md#rutas-a-verificar) y las comprobaciones de destinatario, alteración, revocación, vencimiento y reimportación (FR-002, FR-004; SC-002).

## US3 · Restauración

- [x] T006 [US3] Comprobar en Windows con SQLite 3.55.0 que la instantánea conserva una revisión y un borrador confirmados con WAL activo, que abre íntegra y no recibe ediciones posteriores. [Resultado](research.md#restauración-segura-y-alcance-del-ensayo) (FR-003; SC-003).
- [ ] T007 [US3] Sobre una copia de prueba, comprobar restauración en destino limpio, versión futura, perfil ajeno, interrupción y revalidación de permisos para las rutas de la matriz. Registrar qué puede recuperar el usuario tras perder credenciales (FR-003, FR-004; SC-002, SC-003).

## Avance de las pruebas

- T003 verificó DPAPI entre procesos de la cuenta actual de Windows. Falta una segunda cuenta de Windows y la ejecución de los almacenes nativos en macOS y Ubuntu.
- T004 verificó el binding de ensayo PyNaCl 1.6.2 en Windows. La verificación del binding de producto y el empaquetado Flutter siguen pendientes.
- T005 y T007 pasaron en el prototipo local `WIN-WIN`. Los casos con macOS o Ubuntu esperan su ejecución en los runners. [Resultados](research.md#ejecución-de-las-pruebas-de-b)

## Aceptación

- [ ] T008 Revisar con MauricioART las referencias de diseño, la evidencia por plataforma y los pendientes de implementación. El ADR 0002 quedó aceptado. Registrar el resto de la aceptación y asignar las pruebas de producto a sus incrementos de implementación (FR-005; SC-004).

T003, T004 y el ensayo de instantánea son independientes. T005 requiere una opción de protección y un prototipo autorizado. T007 requiere formato de copia y prototipo de restauración. Los casos que dependan de implementación se transfieren con su estado y evidencia al paquete correspondiente.
