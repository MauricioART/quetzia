# Contrato · Sesión y continuación local

[Especificación](../spec.md) · [Modelo](../data-model.md) · [Apertura existente](../../008-perfil-local/contracts/perfiles.md)

## Operaciones

El adaptador de escritorio ofrece estas operaciones. Usar los identificadores y `Result<T>` de [contracts](../../../packages/quetzia_contracts/lib/quetzia_contracts.dart). Mantener `selectLibrary` para selección en frío, `reopenLast` para el arranque y `closeSession` para el cierre.

| Operación | Entrada | Resultado |
| --- | --- | --- |
| `switchProfile` | Sesión de origen y par de destino elegido | Sesión activada o error acotado. Una referencia de origen vieja se rechaza antes de intervenir en la sesión actual. |
| `rememberBlock` | Sesión, bloque y revisión realmente abiertos, revisión esperada de la posición y operación estable | Recibo mínimo con la revisión de la posición. La plataforma aporta biblioteca y actor. |
| `resumeCandidate` | Sesión vigente | Opción opaca ligada a esa apertura o ausencia. Consultar esta opción es una lectura. Se conserva la entrada `ProfileEntry` de A como alternativa. |
| `openCandidate` | Sesión y opción previamente emitida | Referencia local revalidada para abrir mediante el propietario, o vuelta a la entrada vigente. La opción caduca al cambiar la posición o la sesión. |
| Resolución local de bloques | Par, alumno, actor, bloque y revisión, derivados de la sesión y la posición | El propietario resuelve pertenencia, disponibilidad exacta y permiso con metadatos locales antes de leer contenido. La ausencia del adaptador deshabilita la continuación. |

## Cambio de perfil

1. La aplicación resuelve ediciones pendientes antes de solicitar el cambio. El coordinador comprueba la identidad de origen. Reservar el cambio sin esperas y retirar la sesión visible en ese turno. Notificar a la aplicación para vaciar vistas, rutas, diálogos, consultas y referencias a proveedores. La capa de presentación rechaza respuestas de identidades retiradas antes de renderizarlas.
2. Invalidar la caché del almacén. Dejar de admitir lecturas, escrituras y entregas nuevas. Las operaciones locales previamente aceptadas pueden terminar únicamente en el almacén original si siguen autorizadas. Volver a comprobar permisos dentro del turno del escritor, antes de recuperar recibos. Ante permiso retirado denegar trabajo pendiente. Conservar lo ya confirmado.
3. Esperar el cierre local y la liberación del bloqueo anterior antes de adquirir el destino. Evitar mantener el bloqueo del registro durante el drenaje. Encadenar la apertura interna de A en la misma transición, sin invocar desde la cola otro método que espere esa cola.
4. Validar par, pertenencia, acceso y bloqueo de destino. Resolver la entrada local. Comprobar permiso y vigencia de la transición tras cada espera y justo antes de confirmar la preferencia. Si se solicita cierre durante la apertura, invalidar la transición de inmediato y esperar la limpieza. Tras confirmar, publicar y arrancar el despacho una vez.
5. Un fallo previo a confirmar conserva la preferencia anterior. Si el proceso termina tras confirmar, se revalida el destino guardado en el siguiente arranque. La recuperación de confirmación incierta se basa en el registro durable.

## Límites de acceso

- Aplicar la vigencia en el almacén coordinado, incluidos accesos mediante referencias ya entregadas de `ProfileSession.store`, políticas, lecturas de caché y consultas de entregas. Mantener la compatibilidad de las aperturas directas de #3. Una lectura comprueba contexto y permiso antes de consultar y antes de devolver el resultado. La invalidación por revocación también limpia lo visible mediante una señal de la plataforma.
- Vincular cada consumidor y sus callbacks al ámbito original. Una respuesta tardía de `send` o `recover` nunca consulta la sesión global para decidir dónde escribir. Si el origen se cerró, descartar la respuesta local y dejar pendiente la reconciliación idempotente de #4. La apertura y la navegación funcionan con consumidores externos desconectados.
- La continuación requiere entrada compatible con estudiar, posición vigente y autorización local positiva. Revalidar en la consulta, al pulsar Continuar y al publicar la vista. Si cambia la revisión o desaparece la autorización, descartar la propuesta y recalcular la entrada local. Leer Inicio no mueve la posición.
- Guardar la visita una vez abierta la vista autorizada. Usar el escritor serializado y la identidad de operación de #4. La comprobación de permisos en el turno de escritura debe ser local y síncrona con la revisión vigente. Si el propietario carece de esa información, rechazar la escritura. Evitar esperas externas dentro de una transacción.

## Errores observables

| Situación | Resultado y acción |
| --- | --- |
| Par inexistente, cruzado o revocado | `PERMISSION_DENIED` uniforme. Volver al selector filtrado. |
| Sesión expirada o transición en curso | `INVALID_STATE`. Descartar la respuesta antigua o esperar la transición. |
| Biblioteca ocupada | `STORAGE_ERROR` con `in_use`. Permitir reintento tras liberar. |
| Bloque no resoluble o permiso de bloque insuficiente | Omitir la oferta sin revelar datos del destino. Mantener la entrada permitida. |
| Posición modificada o petición repetida con otra carga | `REVISION_CONFLICT` o `IDEMPOTENCY_CONFLICT`. Conservar la posición confirmada. |
| Error de disco o confirmación incierta | Conservar el trabajo, ofrecer reintento o reapertura según #3 y #4. |

Los diagnósticos usan códigos y acciones acotados. En pruebas se buscan centinelas privados en errores, notificaciones y registros.

## Uso desde el host

El coordinador recibe `blockAccess`, una comprobación síncrona y local con el ámbito, el bloque y su revisión. El propietario aporta `resolveEntry` para determinar si corresponde estudiar. Una sesión con entrada `home` puede ofrecer continuación. Invocar `refreshAccess()` al cambiar los permisos locales, aunque la vista esté inactiva. Al conectar consumidores con estado, usar `dispatchFor` para capturar el par original de cada apertura y conservar la identidad de operación al reintentar.

El host observa `session.invalidated` para retirar vistas, rutas y diálogos. Tras cada espera comprueba `session.isCurrent` antes de publicar. Resuelve ediciones pendientes y llama a `coordinator.switchProfile(session, destino)`. Una respuesta de la sesión anterior debe descartarse aunque se vuelva al mismo par.

Las operaciones de navegación están en la extensión `SessionNavigation`. Consultar `session.resumeCandidate()` al preparar Inicio y `session.openCandidate(offer)` al aceptar. La ausencia de candidato permite seguir con la entrada local. El propietario revalida la referencia antes de cargar contenido. Para guardar, consultar `session.positionRevision()` antes de la visita y enviar `session.rememberBlock(block, operation, expected: revision)` tras abrir el bloque. Si se pierde la confirmación, conservar la operación y la revisión esperada originales para reintentar tras reabrir.
