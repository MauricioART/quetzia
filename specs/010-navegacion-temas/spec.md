# QUETZIA-006-A · Navegación y temas 04

**Rama** `feat/quetzia-006-a-navegacion` · **Fecha** 2026-12-29 · **Estado** Diseño aprobado para el prototipo
**Origen** [#6](https://github.com/MauricioART/quetzia/issues/6) · Primera tarjeta, 12–16 h · QZ-10, Pantallas y Pilar 10.

Una persona que abre Quetzia por primera vez puede empezar a leer con la biblioteca incluida, cambiar el aspecto y consultar una explicación sin perder el lugar. La revisión de A se hará sobre un prototipo con datos sintéticos.

## Escenarios de usuario y pruebas

### US1 · Empezar a estudiar sin conexión (P1)

**Por qué importa.** Crear una cuenta en línea, configurar IA o decidir una meta puede esperar.
**Prueba independiente.** Con la red bloqueada y sin perfiles, completar el recorrido solo con teclado y lector de pantalla.

1. En Bienvenida, crear un perfil con nombre, idioma y zona editables y elegir la biblioteca incluida. Al confirmar aparecen la biblioteca y el primer curso con su disponibilidad y límites.
2. Elegir «Estudiar ahora» abre el bloque autorizado sin meta, plan ni diagnóstico. «Organizar mi estudio» ofrece por separado una vista de ejemplo de meta, tiempo y ruta que se puede abandonar sin guardar.
3. Si faltan recursos, explicar qué falta y ofrecer una alternativa permitida. Ante un error de alta, conservar lo introducido y permitir reintentar sin duplicar el perfil.

### US2 · Leer, consultar y volver (P1)

**Por qué importa.** La explicación debe ayudar a seguir leyendo en el mismo punto.
**Prueba independiente.** Abrir el segundo bloque de ejemplo, situarse en «Ver por qué» y usar solo el teclado.

1. Consultar la explicación, ampliar al 200 %, pasar a ventana estrecha y volver. Al cerrar el detalle y después la explicación, recuperar en cada paso el control que la abrió y el mismo contexto de lectura.
2. Recorrer los siete destinos desde el menú y volver. El encabezado identifica perfil y biblioteca. La selección se distingue también por texto o estado anunciado.
3. Reabrir tras una visita confirmada sin meta. Hoy ofrece «Continuar» antes de proponer organizar el estudio. Si cambia el permiso antes de actuar, se retira el destino y se conserva el acceso permitido.

### US3 · Elegir apariencia y cambiar de perfil (P1)

**Por qué importa.** Cada persona debe poder leer con sus preferencias y mantener su trabajo separado.
**Prueba independiente.** Usar dos perfiles con el mismo nombre y contenidos distinguibles.

1. En Ajustes, alternar Sistema, Claro y Oscuro. Solo Sistema responde al cambio del equipo. Al volver a la lectura se conservan el bloque y el punto de retorno.
2. Cambiar de A a B con una explicación abierta y volver a A. Cada perfil recupera su preferencia durante la demostración. Ningún texto, aviso, foco ni respuesta antigua aparece en otra apertura.

### Casos límite

Una ventana cambia de tamaño con el menú abierto, desaparece el control de retorno, una segunda instancia ocupa la biblioteca, se interrumpe el guardado de posición o se revoca el perfil completo. El recorrido debe permitir recuperar el control sin revelar el contenido retirado.

## Requisitos

### Requisitos funcionales

- **FR-001** · Permitir crear, elegir y recuperar un perfil local. Ofrecer biblioteca incluida e indicar los límites de la importación. Mantener el recorrido sin red, IA ni solicitudes de credenciales.
- **FR-002** · Mostrar en el curso qué se puede estudiar y sus límites. Permitir leer sin meta, acceder a una explicación y a su detalle y regresar. Distinguir las acciones de ejemplo de las operaciones reales.
- **FR-003** · Ofrecer Hoy, Biblioteca, Plan, Progreso, Mapa, Tutor y Ajustes. Por debajo de 900 unidades lógicas sustituir la barra lateral por un menú desplegable y los paneles por páginas. Conservar selección, filtros, posición y foco al volver.
- **FR-004** · Mostrar como máximo una acción principal por vista. Priorizar la lectura vigente, revalidar al actuar y guardar solo visitas efectivas. Abrir Hoy, explicar o cambiar de tema no genera progreso.
- **FR-005** · Aplicar variante 04 con Sistema, Claro y Oscuro por perfil. Con texto al 200 % deben seguir disponibles etiquetas y acciones, con desplazamiento vertical y reducción de movimiento.
- **FR-006** · Permitir el recorrido completo con teclado y lector. Anunciar carga, vacío, espera y error con motivo y siguiente paso. Indicar el foco y las selecciones sin depender del color.
- **FR-007** · Al cambiar o perder acceso, retirar el contexto anterior y descartar respuestas tardías. Si solo falla un bloque, mantener la biblioteca permitida. Ante pérdida del perfil, volver al selector autorizado.

### Entidades

Una apertura corresponde a un perfil y su biblioteca. La visita recuerda un bloque y su versión. El punto de retorno conserva el lugar dentro de una apertura. La apariencia es una elección personal independiente del contenido.

## Criterios de éxito

| Resultado medible | Escenario y requisitos |
| --- | --- |
| **SC-001** · De Bienvenida al primer bloque con cero peticiones a red, IA o credenciales, sin crear meta. Un único perfil tras repetir la confirmación. | US1 · FR-001/002 |
| **SC-002** · En los siete destinos y a ambos lados del cambio de ancho, cada vuelta recupera el origen válido. Cero etiquetas recortadas, trampas de teclado o acciones inaccesibles al 200 %. | US2 · FR-003/006 |
| **SC-003** · En dos reaperturas se ofrece la última lectura permitida sin meta. Cero aperturas revocadas, acciones principales duplicadas o cambios de progreso por consultar. | US2 · FR-004/007 |
| **SC-004** · Los tres modos respetan la elección de cada perfil. En ambas apariencias el contraste de texto ordinario alcanza 4,5 a 1 y el de controles y foco 3 a 1. | US3 · FR-005/006 |
| **SC-005** · Tras A → B → A y revocación quedan cero restos de aperturas anteriores, incluidos anuncios. Cada error ensayado ofrece una salida operable por teclado. | US1–3 · FR-001/006/007 |

## Supuestos y límites

[#1](https://github.com/MauricioART/quetzia/issues/1) y [#2](https://github.com/MauricioART/quetzia/issues/2) están aceptados. [#5 sigue abierto](https://github.com/MauricioART/quetzia/issues/5#issuecomment-8200057346). Se [autorizó implementar A](https://github.com/MauricioART/quetzia/issues/6#issuecomment-8202255432) manteniendo #5 abierto hasta la validación integrada.

A cubre la revisión del prototipo. Se acuerda conservar la apariencia por perfil mientras esté abierto el prototipo. Persistirla entre arranques requiere acordar su almacenamiento. B conserva archivos, credenciales, aislamiento y alternativa en memoria. C comprueba apertura y foco en los tres sistemas. Quedan fuera los motores pedagógicos, la edición, el lector completo y la aceptación del producto con contenido distribuido.
