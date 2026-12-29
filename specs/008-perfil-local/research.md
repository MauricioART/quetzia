# Investigación · QUETZIA-005-A

**Revisión** [main en edbabd3](https://github.com/MauricioART/quetzia/commit/edbabd3cc1bfec18c5850cdcbfe20171c77c4a3b) · 2026-12-29

## Disponibilidad y fuentes

La proyección local se actualizó el 29 de diciembre a las 07:00 UTC. La consulta selectiva de QUETZIA-005 coincidió con [#5](https://github.com/MauricioART/quetzia/issues/5), asignado a MauricioART. Ambas tarjetas estaban abiertas, sin otra reserva ni PR abierto de QUETZIA-005. Se registró [la sesión A](https://github.com/MauricioART/quetzia/issues/5#issuecomment-8177441449) para la primera tarjeta. La única dependencia declarada es [#3](https://github.com/MauricioART/quetzia/issues/3), cerrado con aceptación explícita. [#4](https://github.com/MauricioART/quetzia/issues/4) ya aporta comandos y despacho en la base de trabajo.

El titular autorizó consultar localmente Almacenamiento (archivos y alcance), Diseño técnico (ensamblado y arranque de escritorio) e Interacciones del sistema (contexto y apertura de sesión). Los siguientes apartados documentan las decisiones propuestas para aplicar esas reglas.

## Decisiones y alternativas

| Decisión | Motivo y alternativa evaluada |
| --- | --- |
| Un registro mínimo de plataforma en la raíz de la cuenta | Antes de elegir una biblioteca aún se desconocen su identidad y su ruta. Recorrer carpetas confundiría altas incompletas o copias con bibliotecas autorizadas. El registro identifica los pares utilizables y sus intenciones, sin duplicar el historial académico. |
| Registro SQLite separado de cada biblioteca | Los paquetes actuales ya incluyen SQLite. Una transacción corta puede reservar la operación y otra publicar el alta y la preferencia. Un archivo de preferencias único exigiría resolver escrituras simultáneas y recuperación de reemplazos por plataforma. No se supone atomicidad entre archivos. |
| Conservar `library.db` por par | El [adaptador](../../packages/quetzia_storage/lib/quetzia_storage.dart) y la [copia de migración](../../packages/quetzia_storage/lib/src/migrations.dart) usan ese nombre. La referencia de almacenamiento emplea otro nombre histórico. Se propone preservar el contrato de #3, mantener la jerarquía por UUID y detenerse ante un nombre alternativo existente en destino. Un cambio de nombre o adopción de datos previos requiere un flujo explícito. |
| Preparar en directorio privado y publicar al final | `LibraryStore.open(create: true)` conserva `unfinished` hasta abrir el lector. En el código revisado, un fallo tras confirmar puede llegar a `_release` y borrar el archivo. El [ensayo de inicialización existente](../../packages/quetzia_storage/test/storage_test.dart) cubre el fallo del reloj. Añadir un caso posterior a la confirmación y preservar todo resultado incierto. Hallazgo de lectura, pendiente de reproducción. |
| Operación durable anterior a la biblioteca | El [ADR 0003](../../docs/adr/0003-identidad-comandos.md) identifica los comandos mediante biblioteca, actor y operación. El alta todavía carece de biblioteca. El registro reserva la identidad por cuenta y operación, conserva la petición y genera los IDs una vez. Tras el alta siguen aplicando los comandos existentes. |
| Directorios mediante adaptador de escritorio | [QUETZIA-001](../001-viabilidad-entorno/research.md) ensayó `path_provider` 2.1.6. Verificar la ubicación efectiva en cada host. Solo existen los manifiestos de contracts, core y storage en esta base. Mantener el adaptador de plataforma fuera del núcleo y probar la coordinación con raíz inyectada. |
| Contenido inicial versionado y modo vacío explícito | El repositorio no contiene un curso de distribución ni un puerto de contenido curricular listo. Probar una fuente local de control y su verificación. La ausencia de una versión solicitada conserva el alta pendiente. Una biblioteca vacía elegida por el usuario sí es un resultado válido. |
| Selección explícita y preferencia revocable | Abrir el primer directorio encontrado expondría datos con una referencia incorrecta. Revalidar siempre el par, el titular y la autorización. El [ADR 0002](../../docs/adr/0002-credenciales-y-portabilidad.md) separa credenciales de bibliotecas y permite entrada local aunque falte custodia externa. |

## Consecuencias para la implementación

El [contrato de apertura](../003-esquema-base-sqlite/contracts/local-storage.md) exige perfil y biblioteca autorizados, ruta canónica y creación explícita. `inspectLibrary` comprueba los dos IDs del archivo. El registro y el coordinador deben aportar además alumno y actor válidos. El bloqueo de biblioteca existente cubre una ruta ya conocida. La reserva de una nueva alta necesita exclusión propia antes de que exista esa ruta.

El [despacho de #4](../007-despacho-local/contracts/despacho.md) se activa al abrir. Una apertura de preparación usará cero consumidores. La apertura definitiva debe poder diferir su arranque hasta que se confirme la selección. Conservar el comportamiento automático de los llamadores actuales y evitar dos aperturas simultáneas de la misma ruta.
