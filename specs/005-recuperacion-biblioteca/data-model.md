# Modelo de recuperación · QUETZIA-003-C

El esquema de [A](../003-esquema-base-sqlite/data-model.md) y la [ampliación de B](../004-migracion-politicas/data-model.md) permanecen intactos. Los estados siguientes existen durante un intento de apertura. No se guardan nuevas filas.

## Entidades y relaciones

| Entidad | Información | Reglas |
| --- | --- | --- |
| Biblioteca existente | Identidad de perfil y biblioteca, versión efectiva, catálogo, historial de migración, datos confirmados | Se valida con el WAL asociado. Solo v1 y v2 son admisibles y deben concordar catálogo, historial, checksums, integridad y claves. |
| Intento de apertura | Reserva de ruta, bloqueo, fase, versión observada, ámbito solicitado, estado de copia | Una reserva por ruta y un propietario del bloqueo. El éxito transfiere recursos a LibraryStore. El error los libera. |
| Copia previa | Referencia relativa generada localmente y verificación de v1 dentro del mismo ámbito | Cero o una por intento. Una biblioteca puede conservar varias. Nunca aceptar una ruta suministrada como instrucción de recuperación. |
| Diagnóstico | Motivo, acción, posibilidad de reintento, referencia y verificación opcionales | Corresponde a una sola apertura fallida. Se descarta al reiniciar. Nunca representa una autorización. |

## Transiciones y estado duradero

| Punto de interrupción | Estado de la copia del intento | Estado confirmado al volver | Acción de la siguiente apertura autorizada |
| --- | --- | --- | --- |
| C1 · Destino reservado, antes de copiar | Pendiente, archivo quizá inexistente | v1 | Verificar v1 y crear copia nueva. Ignorar restos. |
| C2 · Copia validada, antes de comenzar la transacción | Verificada | v1 | Conservar copia anterior y repetir con destino nuevo. |
| C3 · Tras ejecutar el script v2, antes de registrar y confirmar | Verificada | v1, sin tablas v2 | Comprobar reversión y migrar una vez. |
| C4 · Confirmación terminada, antes del lector | Verificada | v2, con un registro por versión | Abrir v2 sin migrar ni crear otra copia. |
| Versión futura o estado indeterminado | Ninguna nueva | Original preservado | Detener y seguir el [contrato](contracts/apertura.md). |

Tras un corte no existe un resultado devuelto al llamador. La tabla describe lo que debe demostrar la prueba. No se reconstruye una marca de verificación buscando directorios. Si se desconoce el resultado de confirmar, resolver por estado validado en la siguiente apertura.

## Invariantes

- Para QZ-12 comparar claves, contenido y revisiones del envío, decisión, borrador, consentimiento revocado y omisión. Descartar la caché y reconstruir la lectura sin nuevos efectos.
- Mantener las filas originales de v1, incluida la primera entrada del historial. En v2 la segunda entrada existe exactamente una vez. Conservar revisiones y selectores de B al reabrir una v2 poblada.
- La copia solo pasa de pendiente a verificada después de comprobar versión, ámbito, catálogo, historial, integridad y claves. El éxito de copiar por sí solo es insuficiente.
- Una copia verificada en el pasado no acredita que siga intacta ni autoriza a reemplazar datos. La validez de un archivo nuevo o diferente se comprueba desde cero.
