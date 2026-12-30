# Contrato de interfaz · QUETZIA-006-A

[Modelo](../data-model.md) · [Alta](../../008-perfil-local/contracts/perfiles.md) · [Continuación](../../009-aislamiento-perfiles/contracts/sesion.md)

## Ventana y recorrido

La cabecera identifica perfil y biblioteca autorizados. El menú ordena Hoy, Biblioteca, Plan, Progreso, Mapa, Tutor y Ajustes. «Retomar» es un acceso secundario a la lectura vigente. Omitirlo si duplicaría Continuar. En cada destino conservar una sola acción principal como máximo.

| Vista | Acción y resultado | Foco o anuncio |
| --- | --- | --- |
| Bienvenida | Elegir perfil o crear con nombre, idioma, zona y biblioteca incluida. Mostrar Importar con explicación de su disponibilidad en B. | Primer campo u opción disponible. Ante error señalar el campo, conservar valores y ofrecer reintento. |
| Biblioteca → curso | Mostrar disponibilidad y límites del ejemplo. «Estudiar ahora» abre la lección autorizada, sin plan. «Organizar mi estudio» permite revisar meta, tiempo y ruta simulados y volver sin confirmar cambios reales. | Encabezado del destino. Al volver, curso seleccionado y filtro anterior. |
| Lectura | Mostrar el bloque y la acción siguiente. «Ver por qué» explica el motivo. «Detalle» amplía los datos permitidos. | Ancla de lectura, después título de explicación. Cerrar cada nivel devuelve el foco al activador. |
| Hoy | Priorizar Continuar cuando siga vigente. Sin lectura, ofrecer incorporar contenido si está vacío o elegir meta si falta. Datos pendientes muestran causa y espera. | Anunciar la acción y su motivo una vez. El estado de espera no simula una tarea. |
| Ajustes | Grupo de elección exclusivo Sistema, Claro u Oscuro. Indicar que el prototipo recuerda la elección durante la ejecución. | Anunciar la opción seleccionada sin desplazar el foco. Volver a la lectura conserva el ancla. |
| Plan, Progreso, Mapa y Tutor | Mostrar destino y límite del prototipo con ruta de vuelta. Nunca generar actividad, cifras ficticias de progreso ni solicitudes a IA. | Título, motivo y control de regreso. |

Con anchura ≥ 900 unidades lógicas, navegación lateral y detalle en panel. Por debajo, desplegable y detalle en página. Al cruzar el límite con el menú abierto, cerrar el menú y enfocar el destino seleccionado o el botón equivalente. Usar una sola instancia semántica por acción. Al ampliar, pasar a una columna desplazable sin perder acciones.

Tab y Mayús+Tab recorren cabecera, navegación, contenido y acciones en orden de lectura. Flechas recorren las opciones de un grupo. Intro o Espacio activan según el control. Escape cierra el nivel superior. Un diálogo contiene el foco y tiene cierre explícito. Si el activador ya no existe, enfocar el encabezado válido más cercano. Mantener visible el foco al desplazar. Los cambios de estado se anuncian sin robarlo. Una respuesta de otra apertura jamás se anuncia.

## Frontera con perfiles

1. Inyectar `accountAllowed`, `authorize`, `loadSource`, `resolveEntry` y `blockAccess` desde la composición de prueba con denegación ante incertidumbre. En arranque usar `reopenLast()`. Sin selección, `listProfiles()` y `selectLibrary(pair)` en frío. Recuperar altas con `resumeEnrollment(op)`.
2. `createProfile(op, name, source: ...)` recibe la fuente local verificada. Conservar la operación al reintentar la misma petición. Un recibo repetido no activa la sesión. Comprobar `coordinator.session` y su par antes de publicar. Si falta sesión, ofrecer selección explícita. No sustituir silenciosamente otro perfil.
3. Aplicar [la regla de entrada](../research.md) y consultar `resumeCandidate()` en `home`. Antes de abrir una visita leer `positionRevision()`. Si hay oferta, revalidarla con `openCandidate(offer)`. Una oferta caducada se descarta. Para lectura directa comprobar la referencia con el propietario local. En ambos caminos verificar pertenencia, acceso y versión antes de cargar y antes de presentar.
4. Tras mostrar el bloque por primera vez en esa visita, usar `rememberBlock(block, operation, expected: revision)`. Reintentar un resultado incierto con la misma identidad y carga. Un conflicto exige refrescar sin sobrescribir la posición confirmada. Ni reconstruir widgets ni consultar Hoy vuelve a escribir.
5. Resolver ediciones pendientes antes del cambio voluntario. Al cambiar a otro par, capturar el origen, neutralizar la vista y llamar a `switchProfile(origin, target)` una sola vez. Escuchar `invalidated` y llamar a `refreshAccess()` al cambiar permisos. Descartar respuestas y restauraciones de foco antiguas incluso si coinciden los identificadores. Al salir usar `closeSession()`.
6. Si la biblioteca está ocupada, explicar el bloqueo y permitir reintentar tras liberarla. Si falla la apertura de destino, mostrar el selector permitido. Ante revocación de perfil retirar también diálogos y anuncios. Ante fallo solo del bloque ofrecer una alternativa en la biblioteca. Omitir rutas de disco, contenido privado y mensajes internos en los diagnósticos.

## Variante 04

| Rol | Claro | Oscuro |
| --- | --- | --- |
| Fondo / superficie | `#F6F8F6` / `#FFFFFF` | `#091928` / `#11283B` |
| Texto principal / apoyo | `#102539` / `#526579` | `#F4F8FA` / `#B4C8D5` |
| Acción / texto | `#006D65` / `#FFFFFF` | `#32DFBC` / `#102539` |
| Selección / texto | `#DDF7EE` / `#006D65` | `#133F43` / `#32DFBC` |
| Tarjeta de sesión / texto | `#102539` / `#FFFFFF` | `#17374E` / `#F4F8FA` |

Sistema sigue la luminosidad del equipo en vivo. Claro y Oscuro la ignoran. Segoe UI en Windows y sans del sistema en los demás. Tamaño e interlínea escalables de 36/48 y 21/30 en peso 700, cuerpo 16/24, lectura 18/28 y apoyo 14/21 en peso 400. Usar espaciado base 8 con pasos de 4. Altura de botones ≥ 48, radio 12. Tarjetas con relleno 24–28 y radio 22. Iconos de 24 con nombre accesible. Reservar papaya y pluma para bienvenida y portada. Firma desde 160 px, icono por debajo, con recursos autorizados.

Indicador de foco de 3 unidades separado del borde con un espacio de color de fondo. En superficies normales usar acento. En tarjeta de sesión usar blanco en Claro y acento en Oscuro. Medir el anillo contra el fondo adyacente. Complementar color con texto, marca seleccionada y estado semántico. Respetar reducción de movimiento sin depender de la animación para restaurar foco.
