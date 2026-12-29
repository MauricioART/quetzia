# QUETZIA-005-B · Aislamiento y reapertura sin red

**Aprobada para implementación en 3dcb7da** · 2026-12-29 · `feat/quetzia-005-b-aislamiento`

[Paquete #5](https://github.com/MauricioART/quetzia/issues/5) · [Coordinación](https://github.com/MauricioART/quetzia/issues/5#issuecomment-8191588367) · [Entrega de A](https://github.com/MauricioART/quetzia/pull/68)

## Escenarios de uso y pruebas

### US1 · Cambiar de perfil en el mismo equipo (P1)

Como titular de dos perfiles quiero cambiar entre ellos sin mezclar vistas, respuestas ni trabajo guardado.

**Prueba independiente.** Abrir dos perfiles homónimos con datos distinguibles. Demorar una respuesta del primero y cambiar al segundo. Volver al primero antes de recibir la respuesta antigua.

1. Al aceptar el cambio se oculta el contenido anterior. El nuevo perfil solo muestra datos propios. Al regresar se conservan los borradores confirmados y se consultan de nuevo las vistas.
2. Una respuesta tardía del primer perfil se descarta incluso si ese perfil se ha vuelto a abrir. Un aviso pendiente solo puede producir efectos en su biblioteca de origen.
3. Un destino revocado, cruzado u ocupado ofrece elegir o reintentar. Tras un cambio fallido se conserva la última selección confirmada. Si el cambio ya comenzó, se vuelve al selector sin reactivar una sesión por cuenta del titular.

### US2 · Continuar estudiando sin conexión (P1)

Como estudiante quiero volver al bloque que tenía abierto aunque falte la red o nunca haya configurado IA.

**Prueba independiente.** Visitar dos bloques en un perfil y uno distinto en otro. Cerrar la aplicación y abrir cada perfil dos veces sin conectividad.

1. Cada perfil ofrece continuar en su propio último bloque guardado y permitido. Abrir Inicio o consultar una vista no altera esa posición ni registra avance.
2. Sin posición previa se mantiene la entrada de A. Según el contenido y las metas actuales se ofrece incorporar contenido, elegir una meta o ir a Inicio.
3. Si se interrumpe el guardado se recupera la posición anterior o la nueva completa. Un error de guardado conserva el trabajo de estudio y permite volver a intentarlo.

### US3 · Respetar cambios de permiso (P1)

Como titular quiero que una referencia antigua nunca permita consultar material restringido.

**Prueba independiente.** Guardar una posición. Retirar el acceso al bloque con el perfil aún permitido y, en un ensayo separado, retirar el acceso al perfil completo.

1. Si el bloque falta, cambió de versión o perdió el permiso, se ofrece la entrada local vigente sin revelar título, vista previa o contenido del bloque. Se omite la búsqueda de otro bloque en el historial.
2. Si ya no se permite el perfil, se vuelve al selector autorizado. Se rechazan las operaciones pendientes de autorización y se ocultan también las vistas consultadas previamente.
3. Si el permiso cambia mientras se prepara la continuación, se vuelve a comprobar antes de mostrar el resultado y al aceptar continuar.

### Casos límite

Cambios simultáneos, cierre durante una apertura, selección del mismo perfil, lectores lentos, dos bibliotecas con identificadores de bloque iguales, posición ilegible, almacenamiento lleno y otra instancia activa. Una interrupción del proveedor de IA permite seguir estudiando localmente.

## Requisitos

- **FR-001**. Admitir un único cambio a la vez. Al iniciarlo retirar la sesión anterior de la vista y bloquear nuevas operaciones de esa sesión. Publicar únicamente el destino confirmado y autorizado.
- **FR-002**. Invalidar vistas, resultados y accesos anteriores en el cambio, el cierre o la revocación. Impedir que una respuesta antigua reaparezca tras volver al mismo perfil.
- **FR-003**. Conservar trabajo confirmado y avisos pendientes en su biblioteca. Impedir que tareas de un perfil lean, escriban o notifiquen en otro.
- **FR-004**. Recordar por perfil y biblioteca la última visita permitida y confirmada, incluida la versión del material. Guardarla solo tras la apertura del bloque. Conservar una posición íntegra ante interrupción.
- **FR-005**. Revalidar perfil, biblioteca, bloque y versión con la información local vigente antes de ofrecer y efectuar la continuación. Ante información insuficiente dar acceso solo a lo que se pueda autorizar.
- **FR-006**. Mantener la entrada local sin conexión, proveedor ni credenciales. Una posición inutilizable no impide entrar a una biblioteca válida.
- **FR-007**. Distinguir ocupación, denegación, error al guardar y recuperación necesaria con acciones utilizables. Evitar nombres, rutas, contenido y referencias ajenas en los errores.

**Entidades.** Una sesión identifica una apertura concreta de un perfil y su biblioteca. Una posición identifica el último bloque visitado en esa biblioteca y su versión. La autorización determina qué puede consultar el titular en ese momento.

## Criterios de éxito

| Criterio | Resultado observable |
| --- | --- |
| SC-001 · FR-001/002 | En A → B → A, con resultados demorados en ambos cambios, cero vistas o respuestas antiguas y una sola sesión utilizable tras cada éxito. |
| SC-002 · FR-001/003/007 | En cada cambio fallido, cero activaciones parciales y preferencia anterior intacta. Al liberar la biblioteca se puede reintentar. Cero alteraciones cruzadas de borradores, avisos o recibos. |
| SC-003 · FR-004/006 | En dos arranques consecutivos por perfil sin red ni IA, cada perfil recupera su posición correcta. Cero peticiones externas, solicitudes de credenciales o hechos de aprendizaje por la reanudación. |
| SC-004 · FR-002/005/007 | En todos los casos de referencia ajena, retirada, ausente o incompatible, cero lecturas de contenido sin autorización y cero datos privados en respuestas o diagnósticos. |
| SC-005 · FR-003/004/006 | Tras interrumpir antes y después de guardar, dos reaperturas muestran solo la última posición confirmada. Se conservan los datos previos y se puede continuar sin posición. |

## Supuestos y límites

La dependencia [#3](https://github.com/MauricioART/quetzia/issues/3) está completada. A aporta el alta, la selección en frío y el bloqueo. Los permisos se evalúan con la información disponible en el equipo. Se propone recordar una única posición por biblioteca y ofrecer continuar mediante una acción explícita. La posición conserva la navegación, independientemente de los intentos o del progreso académico.

Se asume trabajo confirmado antes de cambiar. Las ediciones en curso deben resolverse con su propietario antes de aceptar el cambio. Quedan fuera la edición de cursos, la sincronización remota y la construcción de la interfaz completa. La aceptación de escritorio requiere la aplicación integrada y contenido distribuido.
