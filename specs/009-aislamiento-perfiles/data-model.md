# Modelo de datos · QUETZIA-005-B

[Plan](plan.md) · [Contrato](contracts/sesion.md)

## Estado en memoria

El coordinador conserva como máximo una sesión publicada. Cada apertura recibe una identidad nueva, distinta de la generación de caché. Se vincula al par, alumno y actor de A. La plataforma mantiene el permiso vigente y una señal de invalidación para las vistas. El destino en preparación tiene identidad propia y acceso restringido a consultas de apertura. La renovación de permisos requiere una nueva comprobación. Una sesión retirada nunca vuelve a ser válida.

| Estado anterior | Suceso | Estado resultante |
| --- | --- | --- |
| Sin sesión | Selección o reapertura válida | Activa con nueva identidad, entrada de A y continuación opcional |
| Activa | Solicitud del mismo par vigente | Conservar sesión tras revalidar. Volver a resolver cualquier oferta al usarla |
| Activa | Cambio aceptado a otro par | En transición, sin vistas ni sesión pública. Invalidar la identidad saliente antes de esperar el cierre |
| En transición | Otra selección o cambio | Rechazar la segunda petición como ocupada, sin ponerla en espera para ejecutarla después |
| En transición | Destino verificado y preferencia confirmada | Activa con la identidad nueva. Habilitar despacho y publicación en el mismo turno |
| En transición | Cierre solicitado, permiso retirado o error | Cancelar publicación, cerrar recursos y volver al selector. Una confirmación incierta exige releer el registro |
| Activa | Cierre o revocación del perfil | Ocultar y retirar accesos, drenar trabajo local y soltar bloqueo. Cierre repetido comparte el resultado |

## Posición durable

Propuesta de tabla estricta `navigation_state` en el esquema v5 de cada biblioteca. Cero filas indica ausencia de visita. El registro de cuenta v1 conserva exclusivamente la selección de A.

| Campo | Restricción y significado |
| --- | --- |
| `slot` | Entero, clave primaria limitada a 1 y referencia a `library_scope.slot`. El par se deriva del ámbito comprobado por el almacén. |
| `block_id` | Identidad local canónica del bloque dentro de la biblioteca. El resolver debe poder distinguir inequívocamente el recurso. |
| `source_revision` | Revisión canónica del material mostrado, comparada por igualdad estricta con la fuente vigente. |
| `revision_id` | Revisión canónica nueva de la posición para detectar escrituras desactualizadas. |

Comprobar identidades al escribir y leer. La posición se limita al destino. Títulos, texto, permisos, credenciales, rutas de disco y respuestas de estudio quedan fuera de la fila y del recibo. Una referencia sintácticamente inválida o sin destino autorizado anula la oferta. Ante corrupción estructural se aplica la recuperación de #3.

La primera visita exige posición ausente. Las siguientes requieren la revisión esperada. Serializar visitas en orden de apertura confirmada. La transacción sustituye la fila y confirma el recibo mediante #4, sin emitir hechos de aprendizaje. Una repetición autorizada devuelve la revisión originalmente guardada incluso si la persona ya avanzó. Reutilizar la operación con otra carga produce conflicto. Tras perder la confirmación, reabrir y reintentar con la misma operación. Una revisión obsoleta exige releer la posición antes de decidir si la visita todavía es actual.

## Migración

1. Conservar los scripts y huellas v1–v4. En `applyPendingSchemas` completar la fase de entregas solo para origen v3, fijar explícitamente v4 y validar antes del nuevo paso. El origen v4 entra directamente en la fase de navegación.
2. Crear la tabla vacía, registrar la huella de v5, establecer la versión y validar catálogo, historial, integridad y claves externas en la misma transacción. Incluir v5 en el catálogo de referencia y en las aperturas nuevas.
3. Mantener la copia previa verificada y el tratamiento de confirmación incierta de #3. Tras un corte se recupera la versión previa completa o v5 completa. Rechazar versiones futuras antes de abrir el escritor. Los clientes v4 requieren una versión compatible para abrir archivos v5.
4. Comparar todas las filas anteriores, incluidos borradores, políticas, recibos, eventos y marcas de consumidor. La única diferencia prevista en las tablas previas es la nueva entrada de migración. Una biblioteca antigua comienza sin posición.
