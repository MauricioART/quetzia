# Especificación · QUETZIA-004-B · Duplicados, predecesoras y reinicio

**Fecha** 2026-12-28 · **Rama** `feat/quetzia-004-b-despacho` · **Estado** Aprobada por el solicitante en `cfd2062` antes de implementar.

[Paquete #4](https://github.com/MauricioART/quetzia/issues/4) · [Coordinación de B](https://github.com/MauricioART/quetzia/issues/4#issuecomment-8168470543) · [Confirmación y cola de A](../006-comandos-cola-local/spec.md). Referencias de diseño de QUETZIA-004 en Interacciones del sistema (§2 y §5), Almacenamiento (Transacciones y entrega) y Diseño técnico (operación local).

## Escenarios de uso y pruebas

### US1 · Recuperar un cambio sin duplicar sus efectos (P1)

Como persona que retoma una sesión, quiero que cada módulo interesado procese una sola vez un cambio ya guardado, aunque la aplicación se haya cerrado antes de avisarle.

**Prueba independiente.** Confirmar un cambio con un aviso, cerrar antes de entregarlo, abrir dos veces y solicitar dos entregas simultáneas a un módulo y otra a un segundo módulo.

1. Cada módulo aplica su propio efecto una vez. La repetición de una entrega confirmada conserva el resultado y el historial.
2. Un corte antes de confirmar el efecto local deja el aviso recuperable. Un corte después de confirmarlo permite reconocer que ya se aplicó.
3. Si un módulo pide a otro un cambio y pierde su respuesta, repetir la petición recupera la misma confirmación. La entrega solo se completa cuando se conoce ese resultado.
4. Una operación repetida con la misma carga conserva el resultado de A. Reutilizar su identidad con una carga distinta produce conflicto y conserva los avisos originales.

### US2 · Respetar el orden de las correcciones (P1)

Como persona que revisa una actividad, quiero que una corrección dependiente se aplique después de la revisión que corrige y que el resto del trabajo pueda avanzar.

**Prueba independiente.** Presentar primero la revisión R2 de X que requiere R1, después una revisión independiente de Y. Cerrar y reabrir antes de incorporar R1 de X.

1. Cuando el propietario todavía carece de R1, el módulo conserva la espera con la referencia exacta y procesa Y. Una R1 de otra entidad o aplicada solo por otro módulo no satisface la dependencia.
2. Al reabrir, la espera continúa aunque Y ya se haya procesado. Tras confirmar R1 de X, el módulo retoma R2 una sola vez, sin exigir un nuevo cambio del usuario.
3. Si el propietario puede recuperar la revisión ausente, se procesa por la vía autorizada antes de la sucesora. Una dependencia circular o ausente conserva el trabajo pendiente sin repetirlo continuamente.

### US3 · Conservar avisos pendientes ante cambios de acceso o formato (P2)

Como titular de la biblioteca, quiero conservar el trabajo que la aplicación todavía no puede interpretar y proteger la información de cada perfil.

**Prueba independiente.** Actualizar una biblioteca anterior con recibos y avisos, incluir un formato desconocido y un evento válido posterior, retirar el permiso y repetir la apertura.

1. Un formato desconocido queda pendiente con un motivo técnico visible al responsable autorizado. El evento válido independiente sigue su curso. Al disponer de soporte, se recupera el pendiente.
2. Un acceso revocado impide consultar detalles y producir efectos. Al recuperar la autorización, la aplicación vuelve a comprobar el alcance.
3. La actualización conserva recibos, eventos, orden, hechos y trabajo reanudable. Un corte permite recuperar la última versión confirmada. No se deducen entregas de la mera existencia de avisos.

### Casos límite

Una espera puede ocupar la primera página completa. Dos eventos pueden compartir fecha. Un consumidor puede incorporarse después de confirmar el cambio. Una petición rechazada por el propietario o una confirmación incierta mantienen la entrega pendiente. Si el sistema cierra mientras procesa avisos, al volver a abrir debe poder identificar el trabajo restante.

## Requisitos

### Requisitos funcionales

- **FR-001**. Recuperar al abrir la biblioteca autorizada y tras confirmar nuevos avisos las entregas pendientes de cada consumidor suscrito. Leer o avanzar una página nunca confirma una entrega.
- **FR-002**. Confirmar juntos el efecto local y la marca de entrega para cada par consumidor y evento. Evitar duplicados concurrentes y preservar el historial tras un cierre.
- **FR-003**. Para una acción entre propietarios, reutilizar la identidad y carga originales del paso en cada reintento. Exigir confirmación de éxito antes de completar la entrega. Conservar los conflictos sin repetir el efecto.
- **FR-004**. Cuando el efecto requiera una revisión previa, intentar recuperarla con autorización y conservar la espera por consumidor, evento y revisión mientras falte su efecto. Retomar al resolverse la dependencia.
- **FR-005**. Permitir progreso independiente aunque haya esperas, fallos recuperables o formatos desconocidos. Limitar el trabajo de cada recorrido y evitar reintentos continuos sin avance.
- **FR-006**. Verificar biblioteca, identidad, permisos y pertenencia antes de consultar detalles o aplicar cambios. Exponer motivos acotados al responsable autorizado. Excluir datos privados de diagnósticos.
- **FR-007**. Mantener las garantías de actualización, recuperación y repetición aceptadas en #3 y A, incluso con avisos anteriores a B. Mantener la operación local sin proveedor externo.

### Entidades clave

**Evento** identifica un cambio confirmado de una entidad y su revisión. **Consumidor** identifica de manera estable al módulo interesado. **Entrega** relaciona ambos y conserva resultado de procesamiento, intentos y motivo pendiente. **Predecesora** identifica una revisión cuyo efecto exige el consumidor antes de aplicar la siguiente.

## Criterios de éxito

### Resultados medibles

- **SC-001**. Dos consumidores, dos solicitudes concurrentes al primero y dos reaperturas producen exactamente un efecto confirmado por consumidor. En cada corte local hay cero efectos parciales y ningún aviso perdido.
- **SC-002**. Tras perder la respuesta de otro propietario, dos reintentos dejan un único efecto en destino y una entrega completada en origen. Un conflicto deja cero efectos adicionales.
- **SC-003**. Con páginas de un evento y orden X2, Y1, X1, Y1 se completa mientras X2 espera. La espera sobrevive a dos aperturas. El orden final de efectos de X es X1, X2 una sola vez por consumidor. Sin avance, el recorrido termina.
- **SC-004**. Frente a formato desconocido o acceso denegado hay cero efectos indebidos y cero datos privados en los diagnósticos. La operación independiente autorizada progresa y el aviso recuperable se completa una vez tras resolver su causa.
- **SC-005**. En cada formato anterior admitido, dos reaperturas conservan el conjunto de control de #3 y los recibos y avisos existentes de A. Cero confirmaciones inventadas o pérdidas tras una actualización interrumpida.

## Supuestos y límites

Los dos comandos actuales de A generan cero eventos de negocio. La demostración usará productores y consumidores sintéticos sobre el recorrido real de la biblioteca. La tarjeta cubre la infraestructura de entrega local. Las reglas pedagógicas, la activación de nuevos eventos del producto, la sincronización remota y la purga de historial quedan para sus respectivos propietarios.
