# Especificación · QUETZIA-004-A · Confirmar comandos y conservar eventos

**Rama** `feat/quetzia-004-a-comandos` · **Fecha** 2026-12-28 · **Estado** Propuesta para revisión humana

**Entrada** [Paquete #4](https://github.com/MauricioART/quetzia/issues/4), tarjeta A (8–12 h). [Coordinación](https://github.com/MauricioART/quetzia/issues/4#issuecomment-8163255196). Referencias locales autorizadas de Interacciones del sistema (§2 y §5), Almacenamiento (Transacciones y entrega) y Diseño técnico (Complejidad proporcional al dato).

## Escenarios de uso y pruebas

### US1 · Recuperar el resultado de una operación (P1)

Como persona que guarda un borrador, quiero reintentar cuando pierdo la confirmación sin sobrescribir un cambio posterior. El responsable de una biblioteca necesita la misma garantía al registrar revisiones de políticas.

**Prueba independiente.** Guardar la revisión R1, actualizar a R2 y repetir la primera solicitud con su identidad original. Comparar los dos recibos y consultar el borrador vigente.

1. La repetición autorizada devuelve R1 con fecha, versión y referencia originales. La consulta sigue mostrando R2.
2. Dos solicitudes iguales que llegan juntas producen un único cambio y devuelven el mismo resultado. Repetir un lote de políticas preserva el orden, las repeticiones y las resoluciones originales.
3. Cambiar el contenido o destino con la misma clave da conflicto de idempotencia. Con clave nueva y revisión anterior da conflicto de revisión. Ninguno cambia el recurso.
4. Si se pierde el permiso, la repetición se deniega sin revelar si hubo una operación previa. Otra persona autorizada usa su propio espacio de operaciones.

### US2 · Conservar los avisos de un cambio confirmado (P1)

Como responsable de un módulo que depende de otro, necesito encontrar los avisos del cambio aunque la aplicación se cierre antes de responder. Un aviso es un evento local pendiente de entrega.

**Prueba independiente.** Usar un propietario de prueba que declara dos avisos para un cambio. Interrumpir antes y después de la confirmación, reabrir y repetir.

1. Antes de confirmar no queda ningún cambio parcial, recibo ni aviso. Se puede repetir con la misma clave.
2. Tras confirmar existen el cambio, el recibo y los dos avisos en el orden original. Reintentar conserva sus identidades.
3. Un cambio sin consumidor que necesite entrega recuperable conserva su resultado y genera cero avisos. Consultar la cola dos veces no consume nada.

### US3 · Abrir bibliotecas anteriores sin inventar historial (P2)

Como titular, quiero seguir trabajando con una biblioteca anterior sin que aparezcan avisos o confirmaciones de operaciones que nunca se registraron.

**Prueba independiente.** Abrir dos veces cada formato anterior admitido con trabajo guardado y contrastar su contenido original, incluida una política sin resolver cuando exista.

1. Se conservan los datos y se verifica una copia antes de actualizar. Un corte permite identificar el último estado confirmado y volver a abrirlo.
2. Una biblioteca posterior se rechaza sin modificación. Un recibo ilegible impide repetir el efecto y deja un diagnóstico sin contenido privado.

### Casos límite

Una cancelación tardía conserva el resultado confirmado. Si se desconoce el desenlace, se reintenta la misma operación. Un fallo en el último aviso o en el último elemento de un lote deja todo el conjunto sin confirmar. El orden de los avisos no depende de que el reloj avance.

## Requisitos

### Requisitos funcionales

- **FR-001**. Comprobar ámbito, identidad autorizada y pertenencia de las referencias antes de recuperar resultados. Distinguir cada operación por biblioteca, actor e identificador de operación.
- **FR-002**. Comparar tipo, versión, destino, revisión esperada y cuerpo validado. Admitir representaciones equivalentes, ignorar datos de transporte y conservar el orden de listas. Rechazar la reutilización con carga distinta incluso entre comandos.
- **FR-003**. Devolver el éxito original completo en una repetición válida. Solo para operaciones nuevas comprobar revisión vigente, reglas de estado y política aplicables. Un rechazo carece de efectos y no ocupa la clave.
- **FR-004**. Confirmar juntos cambio, resultado y todos los avisos declarados. Ante desenlace incierto permitir recuperación por la misma clave sin anunciar un éxito o fracaso definitivo.
- **FR-005**. Conservar avisos identificables, ordenados y consultables por tramos sin consumirlos. Limitar su contenido a referencias necesarias y metadatos. Excluir datos privados de avisos y diagnósticos.
- **FR-006**. Mantener el trabajo previo y la recuperación de [QUETZIA-003](https://github.com/MauricioART/quetzia/issues/3) sin inferir operaciones antiguas. Ante datos incompatibles preservar el original y bloquear la acción afectada.

### Entidades clave

- **Operación**. Una intención identificada y autorizada, dirigida a un recurso o lote.
- **Recibo**. El resultado de una operación confirmada y la información necesaria para reconocer una repetición.
- **Evento local**. Un aviso de una revisión identificable, vinculado a una operación y a una posición en su biblioteca.

## Criterios de éxito

### Resultados medibles

- **SC-001**. En ambos comandos, dos solicitudes concurrentes iguales y una repetición tras reabrir dejan un solo recibo por clave y devuelven valores idénticos. Tras una actualización posterior se conserva el resultado histórico y el valor vigente.
- **SC-002**. En todos los casos de permiso denegado, carga distinta y revisión antigua se distingue la causa esperada, con cero cambios adicionales y cero resultados privados revelados.
- **SC-003**. Para cero, uno y dos avisos, los cortes antes de confirmar dejan cero efectos parciales. Después de confirmar, dos reaperturas y un reintento conservan exactamente el conjunto original en orden, sin pérdidas ni duplicados.
- **SC-004**. En los dos formatos anteriores se preserva todo el conjunto de control de QUETZIA-003 tras dos reaperturas, con cero recibos o eventos reconstruidos. Las versiones futuras y los resultados ilegibles producen cero escrituras de negocio.

## Supuestos y límites

La base aceptada incluye guardado de borradores y registro de metadatos de políticas. Ninguno publica una evaluación ni activa políticas. El caso con avisos usa datos sintéticos y el mismo mecanismo de confirmación. La garantía de A termina al poder recuperar los eventos. **QUETZIA-004-B** cubrirá entrega repetida, efectos de consumidores, reanudación del despacho y espera persistida de predecesoras. El paquete sigue abierto.
