# Contrato propuesto de despacho local · QUETZIA-004-B

[Modelo de entrega](../data-model.md) · [Contrato del productor](../../006-comandos-cola-local/contracts/comandos.md)

## Entrada y ciclo de vida

El coordinador de la biblioteca suministra un registro local de consumidores autorizados al abrir. Cada inscripción fija identificador estable, tipos de evento, versiones admitidas, regla de dependencia, acceso al propietario y operación de consumo. Dos inscripciones con el mismo identificador se rechazan. Una aplicación sin consumidores registrados sigue abriendo y guardando con las firmas existentes. No hay selección de handlers desde una solicitud de usuario.

Tras abrir correctamente el lector y el escritor se programa un recorrido. Al confirmar eventos nuevos se solicita otro fuera de la transacción. La reautorización, un cambio de soporte o una petición explícita del coordinador también permiten reanudar. Las señales concurrentes de una biblioteca se agrupan. Los avisos en memoria solo reducen la espera. Un reinicio reconstruye el trabajo desde la base.

La operación interna de recorrido recibe un límite de página entre 1 y 100 y devuelve un resultado con cantidades examinadas, completadas, aplazadas y ya confirmadas. Los detalles técnicos se consultan dentro del ámbito autorizado por consumidor y evento. La API pública nunca recibe una conexión de escritura ni la acción de consumo suministrada desde la interfaz.

## Selección y avance

1. Capturar el máximo `seq` confirmado al iniciar la pasada. Recorrer páginas por posición ascendente desde cero hasta ese máximo, con memoria limitada al tamaño de página y al registro de consumidores. Un ciclo solo contempla los pares suscritos a los tipos de evento en esa ventana. Los eventos confirmados después se atienden en la siguiente señal.
2. Comprobar ámbito y suscripción. Antes de interpretar referencias comprobar tipo y versión. Para un tipo suscrito con versión desconocida, guardar el motivo sin interpretar las referencias. Ante una referencia malformada de versión conocida, aislar el evento y continuar. Un tipo sin suscripción conserva la fila de la cola, sin marcas inventadas.
3. Saltar pares completados. Revalidar autorización antes de pedir detalles al propietario y de nuevo al escribir. La selección del lector es provisional. En el turno del escritor comprobar el evento original, la biblioteca y la marca actual. Un ámbito inválido impide incluso la escritura de un diagnóstico en ese archivo.
4. Avanzar el cursor de lectura incluso si un elemento espera. Visitar cada par como máximo una vez por pasada. Si hubo esperas y se confirmó alguna predecesora relevante, repetir sobre la misma ventana. Cada pasada adicional exige al menos una nueva confirmación pertinente. Una ventana finita termina aunque existan ciclos. Ceder el escritor entre entregas.
5. No reiterar sin cambio una versión desconocida, un conflicto o una denegación. Un error recuperable deja disponible el trabajo para la siguiente señal o reapertura. Evitar relanzar el recorrido por sus propias escrituras de estado. Evitar perder una señal recibida mientras el recorrido anterior termina.

## Orden causal

El consumidor indica cuándo el efecto de una revisión requiere otro efecto previo. Comparar biblioteca, consumidor, entidad, familia de eventos compatible y revisión exacta. Las fechas, la posición, una revisión de nombre parecido o la marca de otro módulo no resuelven la dependencia.

Si falta la confirmación previa, buscar primero el aviso correspondiente. Si el aviso existe, permitir que lo procese su turno normal. Si falta, pedir al propietario la revisión identificada fuera del turno del escritor. Incorporar únicamente un evento auténtico recuperado por el propietario mediante su vía durable e idempotente. Si la revisión carece de un evento recuperable o el efecto no está confirmado, guardar la espera. No fabricar avisos a partir de una fecha, de la revisión actual o de una respuesta parcial. Una recuperación que añade un evento nuevo activa la siguiente ventana.

**Ejemplo con límite 1.** X2 se aplaza por X1. Y1 se confirma y el recorrido termina si aún falta X1. Tras reabrir, la espera sigue visible. Cuando aparece X1 en una posición posterior, se confirma y una nueva pasada retoma X2. Una segunda apertura conserva exactamente los tres efectos, en el orden Y1, X1, X2.

## Confirmación de efectos

**Dentro del mismo propietario.** En el escritor único iniciar una transacción breve, revalidar acceso y ausencia de marca completada, comprobar la dependencia y aplicar el efecto local junto a sus eventos derivados y la marca final. La acción solo puede utilizar el contexto transaccional del propietario. No volver a encolar comandos en esa sección. Si hay un rechazo después de mutar, revertir todo. Si procede, persistir el aplazamiento en otro turno condicionado a que no exista ya una confirmación. Una espera detectada antes de mutar se puede confirmar directamente.

**Entre propietarios.** En ausencia de una identidad específica del contrato de dominio, derivar el identificador de operación de la identidad original, biblioteca, consumidor, ID del evento y paso de destino con codificación estable y espacio de nombres interno. La identidad del actor interno y la solicitud se mantienen estables. El adaptador extrae los metadatos de origen dentro del límite autorizado, sin exponerlos en el sobre. La carga se reconstruye desde la revisión inmutable identificada. Si falta esa revisión, esperar. Respetar las identidades específicas de cada propietario.

Ejecutar la llamada idempotente fuera del turno del escritor. Tras éxito, volver a comprobar ámbito y marca antes de completar. Si se pierde la respuesta, el siguiente intento usa la misma clave, incluso si el destino ya confirmó. Un conflicto conserva el aviso pendiente con diagnóstico. Cada paso de un flujo con varias llamadas conserva su propia identidad. Un cierre intermedio permite repetir pasos confirmados y recuperar sus recibos.

**Cierre.** Detener nuevas selecciones y drenar el trabajo local admitido antes de liberar las conexiones. Si el cierre impide guardar la confirmación de una llamada a otro propietario, conservar el evento para reintento. Una respuesta tardía de una instancia cerrada jamás escribe en una nueva apertura. Reutilizar la retirada del escritor ante confirmación incierta y descartar la caché después de cambios locales confirmados.
