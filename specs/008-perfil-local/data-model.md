# Modelo local de perfiles y bibliotecas · QUETZIA-005-A

[Especificación](spec.md) · [Contrato](contracts/perfiles.md) · [Decisiones](research.md)

## Propiedad de los datos

El registro `registry.db` propuesto pertenece a la cuenta del sistema, con formato propio v1. Las bibliotecas conservan su esquema v4. El registro guarda identidad, estado de preparación y selección. Los intentos, borradores, permisos de contenido y checkpoints siguen con sus propietarios en la biblioteca. Las credenciales se mantienen en custodia de plataforma.

| Entidad propuesta | Campos e invariantes |
| --- | --- |
| `profile` | `profile_id` UUID canónico como clave. `display_name` recortado, no vacío y no único. `learner_id` UUID y `actor_id` opaco, estable y no vacío, asignados por la plataforma al alta. En A cada perfil nuevo tiene su propio alumno y actor. Estado `preparing` o `ready`. |
| `library` | `library_id` UUID único, `profile_id` referencia obligatoria. Par único para las referencias compuestas. Estado `preparing` o `ready`. Opción inicial `empty` con versión de formato, o `installed` con ID, versión y huella de la fuente de confianza. Es procedencia inicial, no un recuento del contenido actual. |
| `enrollment` | `operation_id` opaco no vacío, único en el registro de la cuenta. Petición inmutable con versión, nombre normalizado y opción inicial exacta. Par reservado único con referencia compuesta, `stage_id` UUID único generado internamente y fase `reserved`, `prepared` o `ready`. La fila final conserva el resultado original para reintentos. |
| `selection` | Cero o una fila de preferencia, con clave fija y referencia compuesta a perfil y biblioteca. Solo permite pares listos. Se escribe en la misma transacción que la publicación inicial o al confirmar una selección posterior. |

Activar claves externas en cada conexión. Validar formato, historial del registro, integridad y coherencia de las referencias antes de usarlo. Rechazar formatos futuros, filas huérfanas y combinaciones de estado imposibles. Validar UUID al leer y escribir. El nombre se conserva como texto, nunca se interpola en rutas. El selector distingue homónimos mediante una referencia visible, ampliándola hasta distinguirlos.

## Ubicación y límites

La raíz canónica proviene del adaptador de la cuenta. Propuesta compatible con la convención de datos de escritorio de las referencias autorizadas.

| Host | Resolución propuesta |
| --- | --- |
| Windows | Carpeta local de datos del usuario bajo `LOCALAPPDATA`, subcarpeta de producto `Nexo`. |
| macOS | Application Support del usuario dentro del contenedor cuando proceda, subcarpeta `Nexo`. |
| Linux | `XDG_DATA_HOME` absoluto o la ubicación predeterminada `~/.local/share`, subcarpeta `nexo`. |

Validar la raíz que resuelva el adaptador para evitar doblar el sufijo de producto. Si no hay raíz local utilizable, devolver error de directorio. En una cuenta nueva crear el registro mediante reserva exclusiva y transacción de inicialización. Si falta el registro y ya existe material de perfiles o preparaciones, preservar el conjunto y ofrecer recuperación. Una consulta a un espacio vacío puede devolver una lista vacía antes de crear el registro.

- Preparación privada dentro de la raíz en `staging/{stage_id}/`.
- Destino definitivo `profiles/{profile_id}/libraries/{library_id}/library.db`. El bloqueo y auxiliares pertenecen al directorio del par.
- El adaptador deriva todos los segmentos desde constantes e IDs validados. Verificar componentes y destino antes de crear, abrir o promover. Rechazar redirecciones, enlaces, uniones y escapes, incluidos los archivos de bloqueo. Ante destino inesperado o si no puede garantizarse una promoción sin reemplazo, conservar ambas ubicaciones y detener la operación.

## Transiciones y recuperación

| Situación durable | Decisión al reintentar bajo exclusión |
| --- | --- |
| Sin intención | Tras autorización y validación de entrada, reservar perfil, biblioteca e intención en una transacción. Antes de su confirmación no se preparan archivos. |
| `reserved` y preparación ausente | Crear en la ubicación privada reservada. Un corte previo a la inicialización puede dejar restos. Si son parciales y propios, reservar otra preparación bajo los mismos IDs, conservando los restos para diagnóstico. |
| `reserved` con base válida | Verificar ámbito, versión y resultado de la instalación. Continuar el paso incompleto por su identidad estable. Cerrar y volver a abrir antes de marcar `prepared`. |
| `prepared` con solo preparación válida | Cerrar conexiones, promover el directorio completo dentro de la raíz sin sobrescribir y volver a comprobarlo en destino. |
| `prepared` con solo destino válido | Reconocer el corte posterior a la promoción. Abrir el destino existente y confirmar las tres filas como `ready` junto a la preferencia. |
| `ready` | Devolver el resultado de alta si coincide la petición. El reintento no modifica una preferencia más reciente. Toda apertura posterior exige nueva autorización. |
| Ausencia de ambas ubicaciones tras preparar, doble presencia, corrupción, versión futura, ámbito distinto o procedencia incierta | Conservar los archivos y la última selección confirmada. Solicitar recuperación explícita. No deducir éxito por el nombre de una carpeta. |

Una biblioteca ya publicada y ausente jamás vuelve a la fase de creación. En un corte durante una confirmación, descartar la conexión incierta, releer el registro y decidir por el estado durable. La referencia seleccionada es una preferencia, nunca una autorización ni un bloqueo.

## Primer arranque del registro

Una cuenta limpia puede listar sin inicializar archivos. Para la primera alta, adquirir la exclusión de la raíz y preparar el catálogo en un archivo temporal hermano, con la conexión cerrada y el formato validado antes de su publicación exclusiva. Confirmar el catálogo vacío antes de aceptar la primera intención. Un corte entre esos pasos deja un catálogo vacío comprobable o un temporal sin altas aceptadas. Solo se puede repetir la inicialización si no existe registro definitivo ni material de perfiles o preparaciones de biblioteca. Un registro existente ilegible, incluso vacío de bytes, requiere recuperación. No se inicializa encima.

La exclusión de raíz protege la preparación entre instancias cooperantes. Usar siempre el mismo archivo de bloqueo, sin eliminarlo al soltarlo. Los procesos que pierden la disputa por el registro devuelven ocupación antes de asignar IDs. Quien adquiera ese bloqueo pero encuentre una biblioteca activa libera la reserva y conserva la selección anterior.
