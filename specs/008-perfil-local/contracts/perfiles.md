# Contrato propuesto · Perfil local y biblioteca inicial

[Modelo](../data-model.md) · [Plan](../plan.md) · [Puertos de referencia](../../002-nucleo-dart/contracts/local-ports.md)

## Frontera de aplicación

La composición de escritorio crea un coordinador por cuenta en el isolate propietario de las aperturas. Inyecta resolución de directorio, autorización local, reloj, generación de IDs, fuente de contenido instalado y consumidores registrados. La interfaz aporta elecciones tipadas y una identidad de operación estable. Las rutas, conexiones, identidad de alumno, actor y acciones de consumo permanecen dentro de la plataforma.

| Operación propuesta | Entrada | Resultado observable |
| --- | --- | --- |
| `listProfiles` | Contexto local de la cuenta | Vista inmutable de pares listos y permitidos con nombre y referencia distinguible, opción recordada si procede y acciones autorizadas para retomar altas propias. No abre bibliotecas ni inicia altas. |
| `createProfile` | `OperationId`, nombre y elección inicial | Recibo con IDs de perfil y biblioteca, versión de la petición y procedencia inicial. Misma operación y petición devuelven el mismo recibo. El alta nueva devuelve acceso a la sesión solo tras activar el par. |
| `resumeEnrollment` | Referencia opaca a una intención de la cuenta | Recupera la petición persistida aunque se haya perdido el estado de la interfaz. Continúa según la fase o devuelve el recibo confirmado. |
| `selectLibrary` | `EntityId<Profile>` y `LibraryId` de un par ofrecido | Sesión autorizada, contexto de consulta y destino de entrada. Exige una sesión previa cerrada. |
| `reopenLast` | Contexto de arranque | Pasa por la misma autorización y apertura que la selección manual. Sin preferencia ofrece crear o elegir. Una preferencia fallida ofrece elegir o recuperar. |
| `closeSession` | Referencia de sesión vigente | Deja de admitir operaciones, invalida el acceso, espera el cierre real y libera la reserva. Repetir el cierre comparte el resultado. |

Usar `Result<T>` y los identificadores de [quetzia_contracts](../../../packages/quetzia_contracts/lib/quetzia_contracts.dart). El recibo de creación es estable. Una sesión es transitoria. Si la respuesta original se pierde, el cliente recupera el recibo y puede seleccionar el par explícitamente. Repetir una creación confirmada no vuelve a abrir la sesión ni desplaza otro perfil.

## Alta y arranque

1. Resolver la raíz. Reservar en memoria la operación de ciclo de vida por raíz antes del primer paso asíncrono y adquirir un bloqueo de sistema del registro para altas, recuperación y cambios de selección. Serializar solicitudes locales idénticas. Otra instancia ocupada recibe `in_use` y puede reintentar con la misma identidad. El bloqueo del registro dura solo la transición. Las lecturas de catálogo usan una instantánea confirmada.
2. Verificar la cuenta antes de consultar recibos. Comparar la petición versionada completa, incluidos nombre recortado y elección de contenido. Una actualización del instalador no cambia la versión registrada. Persistir las identidades una sola vez antes de materializar la biblioteca.
3. Crear únicamente dentro de una preparación nueva con `LibraryStore.open(create: true)` y despacho vacío. Para el modo instalado, resolver ID y versión mediante el catálogo local de confianza. Validar manifiesto y huella contra el paquete distribuido. El propietario instala los recursos por la identidad del alta y confirma un recibo de instalación verificable por par y versión. Una repetición reconoce ese recibo. La opción vacía omite esa instalación. Un fallo de verificación conserva la elección original.
4. Cerrar el escritor de preparación y comprobar el archivo con `create: false`, el par esperado y el resultado de instalación. Cerrar de nuevo antes de mover. Seguir las [transiciones durables](../data-model.md). Ninguna transacción del registro permanece abierta mientras se prepara contenido o se espera a otro propietario.
5. Para activar, revalidar autorización y pertenencia del par en el registro antes de abrir su archivo. Resolver alumno y actor estables del perfil. Exigir la reserva y bloqueo de biblioteca de #3, validar versión, ámbito y migraciones. Revalidar acceso antes de confirmar la preferencia. Si el registro falla, cerrar la apertura provisional y reconciliar al reintentar.
6. Tras confirmar, entregar una sola sesión, iniciar una vez el despacho de #4 y liberar la exclusión del registro. El bloqueo de biblioteca permanece hasta el cierre. La consulta de Inicio deriva su acción del contenido y metas actuales, nunca solo del modo de alta. Sin contenido ofrece incorporarlo. Con contenido y sin meta ofrece elegirla. Para otros casos entregar el contexto validado a Inicio. La reanudación del último bloque corresponde a B.

## Errores y privacidad

| Condición | Resultado y acción |
| --- | --- |
| Nombre vacío o elección mal formada | `INVALID_INPUT`. Corregir antes de reservar. |
| Identidad de operación reutilizada con otra solicitud | `IDEMPOTENCY_CONFLICT`. Conservar la petición inicial. |
| Cuenta o par no permitido, inexistente o cruzado en una selección externa | Misma respuesta `PERMISSION_DENIED` antes de abrir archivos o devolver metadatos del par. Volver al selector autorizado. |
| Nueva selección con sesión viva | `INVALID_STATE`. Cerrar primero. B orquestará el cambio completo. |
| Biblioteca ocupada | `STORAGE_ERROR` con `in_use` y `wait`. Ofrecer volver a la instancia activa o reintentar. |
| Versión futura o archivo inválido en un par autorizado | Conservar las acciones de [recuperación](../../../packages/quetzia_storage/lib/src/recovery.dart) de #3. Usar una versión compatible o preservar para diagnóstico. |
| Preparación o selección incierta, falta de espacio o contenido solicitado ausente | Error de almacenamiento con motivo acotado. Ofrecer revalidación de la misma intención o recuperación según la fase. |

Los diagnósticos contienen operación, módulo, instante y código técnico. Excluir nombres, contenido, rutas absolutas, credenciales y mensajes nativos. El aviso al usuario comunica la acción disponible y evita revelar la existencia de una biblioteca ajena.

## Entrega a QUETZIA-005-B

El coordinador es dueño de la sesión. B deberá invalidar vistas, operaciones pendientes y cachés de la anterior, revalidar permisos y descartar respuestas tardías. La selección guardada apunta al par. El último bloque pertenece a la navegación del perfil y se resuelve contra el permiso vigente tras abrir ese par.
