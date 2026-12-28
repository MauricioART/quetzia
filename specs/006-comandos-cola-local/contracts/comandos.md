# Contrato de confirmación y lectura local · QUETZIA-004-A

[Requisitos](../spec.md) · [Modelo](../data-model.md) · [Puertos de 002](../../002-nucleo-dart/contracts/local-ports.md)

## Entrada e identidad

Se mantienen `LibraryStore.execute(DraftInput, CommandMeta)` y `PolicyPorts.execute(List<PolicyMetadata>, CreateCommandMeta)`. El llamador proporciona un ámbito autorizado y conserva la clave de operación hasta resolver la respuesta. La clave exacta es `(libraryId, actorId, operationId)`. Cambiar de comando no abre otro espacio de claves.

El propietario captura la solicitud antes de encolarla. Valida forma y límites existentes. Usa los IDs locales en su forma canónica, sin alterar el texto opaco. La huella incluye únicamente los cinco campos del sobre. Ejemplo sintético de bytes UTF-8 antes del resumen, sin salto de línea final.

```json
{"body":{"payload_ref":"ref-a"},"expected_revision":null,"target":"00000000-0000-4000-8000-000000000001","type":"draft.save","version":1}
```

- `draft.save` usa el intento como destino. Crear usa revisión nula y actualizar exige UUID de la revisión esperada. El cuerpo contiene la referencia privada opaca, nunca el contenido del borrador.
- `policy.adapt` v1 usa la biblioteca como destino y revisión nula. El cuerpo contiene `records`, lista de objetos con `revision_id`, `policy_id`, `kind`, `selector_version` (incluido nulo), `payload`, `payload_schema_version` y `source_ref`. Son los valores de la instantánea normalizada. Orden y multiplicidad forman parte de la petición.
- Un único serializador de `quetzia_core` recorre mapas por nombre ascendente de clave (orden de unidades UTF-16 de Dart), sin espacios, con escape JSON y salida UTF-8 sin BOM. Preserva listas. Solo las colecciones declaradas conjuntos se ordenan por ID. Fechas tipadas en UTC con seis decimales y cantidades decimales de dominio en su escala exacta declarada. No interpretar textos opacos como fechas o números.
- Para conservar la igualdad de origen de v2, el adaptador representa el `payload` de políticas como la **cadena JSON canónica de v2** producida por `canonicalPayload` sobre la copia normalizada. Así se evita reinterpretar números opacos en otra plataforma. Probar claves permutadas, anidamiento y distinción de números conforme al formato previo. No se modifica el serializador histórico.
- Excluir transporte, credenciales, contador de reintentos, hora de ejecución y revisiones generadas. El adaptador calcula SHA-256 con `crypto`. Fijar vectores byte a byte en VM y Chrome y verificar el resumen en almacenamiento. Cambiar la codificación exige compatibilidad con las claves ya persistidas.

## Precedencia y atomicidad

1. Rechazar escritor cerrado y ámbito incompatible. Capturar entrada válida e inmutable. Ordenar por la cola de la biblioteca. Al obtener el turno, abrir `BEGIN IMMEDIATE` y comprobar de nuevo el ámbito autorizado, actor y pertenencia de referencias. Para borradores comprobar intento y alumno antes de buscar el recibo. No exponer la existencia de datos ajenos. La aplicación debe cerrar el ámbito al revocar el acceso y revalidar antes de admitir nuevas operaciones.
2. Consultar por clave. Si existe y la huella difiere, devolver `IDEMPOTENCY_CONFLICT`. Si coincide, verificar y decodificar el recibo del tipo original. Devolver el mismo `Ok` sin validar de nuevo la revisión vigente, recalcular el resultado, actualizar la caché ni generar eventos.
3. Para una clave ausente, comprobar estado, revisión y política. Una actualización obsoleta da `REVISION_CONFLICT`. Conservar `INVALID_STATE` para crear un borrador ya existente o editar tras enviar. Conservar el conflicto de revisión por procedencia incompatible de una política con clave nueva.
4. El propietario opera sobre el mismo escritor y devuelve el valor y los eventos declarados en orden. Insertar el recibo y después cada evento. Confirmar una vez. Invalidar la vista solo tras un cambio confirmado. Fuera de la transacción se puede avisar al despachador. La cola en disco basta aunque se pierda el aviso.
5. Cualquier `Err` o excepción antes de confirmar exige reversión. Convertir el rechazo en un aborto interno y traducirlo al salir de la transacción. No encolar otra escritura dentro de la misma. No realizar llamadas externas ni esperar al usuario con el escritor ocupado.

| Situación | Resultado observable |
| --- | --- |
| Biblioteca incompatible, actor no autorizado o intento no accesible | `INCOMPATIBLE_CONTEXT`, `PERMISSION_DENIED` o el mismo `UNKNOWN_REFERENCE` para intento ajeno e inexistente, sin consultar el recibo. |
| Entrada inválida, regla incumplida o cancelación antes de confirmar | Código del propietario, sin reservar clave. No se introduce un parámetro público de cancelación. |
| Espera de bloqueo agotada | `STORAGE_ERROR` recuperable, sin bucle de reintentos. Reutilizar la clave. |
| Fallo de recibo, evento o restricción interna | Revertir todo. `STORAGE_ERROR` con causa acotada. Un conflicto interno de evento no representa una repetición válida. |
| Confirmación incierta o reversión sin verificar | Invalidar caché, impedir nuevas operaciones sobre la conexión dudosa, cerrar y reabrir. `STORAGE_ERROR` con indicación de reintentar la misma clave. Un recibo ilegible bloquea la repetición. |
| Cancelación posterior a confirmación conocida o respuesta perdida | Prevalece el éxito. Si el llamador perdió la respuesta, lo recupera con la misma clave y la misma carga. |

## Lectura para QUETZIA-004-B

Operación interna propuesta `readOutbox(afterSeq, limit)` sobre la conexión de lectura de la biblioteca autorizada. Cursor inicial 0, entero no negativo, límite propuesto 1–100. Leer `seq > afterSeq` en orden ascendente con `limit + 1` para detectar si queda otra página. Devolver como máximo `limit` sobres, la última posición devuelta o el cursor original si está vacía, y la señal de continuación. Rechazar argumentos inválidos. No exponer SQL, cuerpo, referencia privada ni identidad de comando al consumidor.

Cada sobre conserva posición, identidad, tipo, versión, biblioteca, entidad, revisión, fecha y referencias causales permitidas. Mantener localizable una versión desconocida por identidad y versión sin interpretar su contenido. La posición solo pagina. B debe recuperar eventos sin marca aunque el proceso haya leído otros posteriores, revalidar permisos al pedir detalles al propietario y persistir las esperas. Quedan fuera de A la entrega, la confirmación de consumo y la ejecución de efectos dependientes.
