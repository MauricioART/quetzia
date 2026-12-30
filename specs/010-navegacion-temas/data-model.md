# Modelo de presentación · QUETZIA-006-A

[Plan](plan.md) · [Contrato](contracts/navegacion.md) · [Sesión de 005-B](../009-aislamiento-perfiles/contracts/sesion.md)

## Identidad y vida útil

| Dato | Campos y fuente | Regla |
| --- | --- | --- |
| Apertura | Instancia de `ProfileSession`, par perfil/biblioteca, contexto y generación de navegación | Una sola vigente. Verificar identidad e `isCurrent` después de cada espera. El mismo par reabierto posee otra identidad. |
| Preferencias de ejemplo | Perfil dentro de la cuenta, idioma, zona, Sistema/Claro/Oscuro | Sin elección usar Sistema. Conservar en memoria hasta terminar el proceso. El brillo resultante se deriva del modo y del equipo. No guardar el brillo como elección. |
| Entrada local | `ProfileEntry`, estado confirmado de contenido y meta, oferta opcional | La ausencia sin confirmar queda pendiente. La oferta opaca pertenece a una única apertura. |
| Ruta | Destino, referencia tipada opcional, revisión y clave de retorno | Las referencias autorizadas se resuelven en la apertura. No serializar permisos ni cuerpos de bloque en rutas. |
| Retorno | Ruta de origen, filtros, selección, ancla de bloque, desplazamiento y clave de foco | Restaurar solo en la misma apertura. Al cambiar escala priorizar ancla y control sobre píxeles absolutos. |
| Visita | `NavigationBlock`, revisión previa de posición, operación y resultado | Una operación por visita efectiva. Reusar en reintento idéntico. La versión del material y la revisión de posición son distintas. |
| Estado visible | Carga, disponible, vacío confirmado, pendiente o error con acción y mensaje acotado | Un único destino principal o ninguno si está pendiente. Anunciar solo transiciones vigentes. |

## Transiciones

| Origen y señal | Destino | Efecto permitido |
| --- | --- | --- |
| Arranque → sin preferencia válida | Bienvenida | Listar opciones autorizadas y altas recuperables. |
| Bienvenida → alta o selección | Apertura en curso | Deshabilitar doble confirmación. Conservar campos y operación de alta ante incertidumbre. |
| Apertura vigente → sin lectura previa | Biblioteca o Hoy | Sin meta mostrar Biblioteca en primer uso. Con meta mostrar Hoy. Con biblioteca vacía ofrecer incorporación. |
| Apertura vigente → oferta válida | Hoy | Mostrar Continuar. La consulta deja intacta la posición. |
| Curso o Continuar → lectura autorizada | Bloque visible | Registrar una visita después de mostrarlo. Descartar respuestas sustituidas por otro destino. |
| Lectura → explicación → detalle → vuelta | Origen inmediato | Apilar y retirar un retorno por nivel. No repetir la visita. |
| Cambio de tema, escala o tamaño | Misma ruta lógica | Reorganizar y restaurar foco. Mantener operación y bloque. |
| Revocación de bloque | Entrada permitida | Retirar contenido, explicación y oferta. Volver a consultar sin revelar el título retirado. |
| Cambio a otro par o revocación del perfil | Estado neutro | Invalidar rutas, mensajes, semántica, tareas pendientes de vista y foco antes de presentar el destino o selector. |

Un cambio a la misma pareja vigente conserva la apertura. En A → B → A se descartan tanto las cargas de la primera A como las devoluciones de foco encoladas. Las operaciones de almacenamiento ya admitidas se rigen por 005-B. No se crean tablas, archivos de preferencias ni historial paralelo.
