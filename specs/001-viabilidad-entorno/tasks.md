# Tareas de QUETZIA-001-A

[Especificación](spec.md) · [Plan](plan.md) · [Issue #1](https://github.com/MauricioART/quetzia/issues/1)

## Preparación

- [x] T001 Verificar el issue y sus dependencias con `issue-context`, registrar el responsable en GitHub y vincular el alcance en `specs/001-viabilidad-entorno/spec.md`.
- [x] T002 Registrar la matriz objetivo confirmada por el usuario en `specs/001-viabilidad-entorno/spec.md`.

## US1 · Entorno reproducible

**Prueba independiente.** Obtener un resultado observado de compilación y apertura por plataforma, o identificar el primer paso bloqueado.

- [x] T003 [US1] Inventariar el acceso y las herramientas observadas y contrastar versiones candidatas y licencias directas en `specs/001-viabilidad-entorno/research.md` (FR-001, SC-001, SC-002).
- [x] T004 [US1] Confirmar SDK y herramientas nativas de Windows. Compilar y abrir el ejecutable. [Resultado del 27 de diciembre](research.md#ejecución-t004-en-windows-x64) en `specs/001-viabilidad-entorno/research.md` (FR-002, SC-001).
- [ ] T005 [US1] Comprobar acceso a macOS arm64, compilar, abrir y registrar el resultado o el bloqueo en `specs/001-viabilidad-entorno/research.md` (FR-002, SC-001).
- [ ] T006 [US1] Compilar en Ubuntu x64, abrir en una sesión de escritorio y registrar el resultado o el bloqueo en `specs/001-viabilidad-entorno/research.md` (FR-002, SC-001).

  [Resultados de T005 y T006 en Actions](research.md#t005-y-t006-en-github-actions) · Ambos runners verificados y ambas compilaciones Release correctas. Apertura interactiva pendiente.

- [ ] T007 [US1] Verificar la resolución de dependencias, los avisos de licencia y las operaciones de los plugins en cada plataforma según `specs/001-viabilidad-entorno/quickstart.md` (FR-001, FR-002, SC-002).
  - [x] Windows 11 x64 · [7/7 comprobaciones correctas, versiones y bloqueos resueltos](research.md#t007-en-windows-x64).
  - [ ] macOS 15 arm64 · Ventana confirmada. Directorio y persistencia correctos. Almacén seguro fallido, selector y navegador pendientes. [Evidencia](research.md#t007-en-escritorios-de-macos-y-ubuntu)
  - [ ] Ubuntu 24.04 x64 · Siete comprobaciones automatizadas aprobadas en Xvfb. Pendiente observar la página en el navegador. [Evidencia](research.md#t007-en-escritorios-de-macos-y-ubuntu)

## US2 · Conector, costes y capacidad

**Prueba independiente.** Revisar la evidencia del proveedor y confirmar los recursos con el responsable.

- [x] T008 [US2] Identificar el flujo oficial de suscripción y la evidencia que falta para Quetzia en `specs/001-viabilidad-entorno/research.md` (FR-003, SC-003).
- [ ] T009 [US2] Confirmar licencia y elegibilidad. Si hay acceso autorizado, verificar con una cuenta de prueba autorización, inferencia con cargo al plan y revocación. Registrar resultados o impedimentos en `specs/001-viabilidad-entorno/research.md` (FR-003, SC-003).
- [ ] T010 [US2] Confirmar disponibilidad semanal y costes pendientes con MauricioART y registrar la decisión en `specs/001-viabilidad-entorno/research.md` (FR-003, SC-003).

## Revisión de la tarjeta

- [ ] T011 Contrastar el inventario con los criterios del issue y confirmar con MauricioART la referencia de diseño antes de fijar la configuración de producto. Registrar la aprobación de la tarjeta A en `specs/001-viabilidad-entorno/research.md`.

La investigación preliminar T003 y T008 se puede revisar por separado. Las ejecuciones de T004–T006 requieren confirmar la matriz en T002 y el acceso a cada host. Su evidencia se puede recopilar por separado y consolidar en el inventario. T007 requiere el entorno correspondiente. T009–T010 se pueden preparar mientras se confirman los hosts. T011 revisa los resultados de ambas historias. La estimación vigente de la tarjeta A es 8–12 h.
