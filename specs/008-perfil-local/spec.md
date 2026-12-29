# Especificación · QUETZIA-005-A · Perfil local y biblioteca inicial

**Rama** `feat/quetzia-005-a-perfil-local` · **Fecha** 2026-12-29 · **Estado** Aprobada para implementación en la revisión b697a0d

[Paquete #5](https://github.com/MauricioART/quetzia/issues/5) · [Sesión A](https://github.com/MauricioART/quetzia/issues/5#issuecomment-8177441449) · [Dependencia aceptada #3](https://github.com/MauricioART/quetzia/issues/3)

## Escenarios de uso y pruebas

### US1 · Empezar en el equipo sin conexión (P1)

Como persona que abre Quetzia por primera vez, quiero crear un perfil y encontrar mi biblioteca disponible aunque no tenga red ni haya configurado IA.

**Prueba independiente.** En una cuenta de escritorio sin perfiles, abrir la aplicación y solicitar un alta. Repetir la solicitud después de perder la respuesta.

1. La apertura inicial ofrece crear un perfil. Consultar las opciones por sí solo crea cero perfiles.
2. Tras elegir un nombre y confirmar, se puede abrir una sola biblioteca con la versión inicial elegida. El contenido instalado y validado permite elegir una meta. Si se elige empezar sin contenido, la siguiente acción es incorporarlo. No se inventan cursos, metas ni progreso.
3. El reintento de la misma alta conserva perfil, biblioteca y versión iniciales. Cambiar la petición durante el reintento produce un conflicto y conserva lo anterior.

### US2 · Retomar un alta interrumpida (P1)

Como titular, quiero recuperar el alta aunque la aplicación se cierre mientras prepara la biblioteca.

**Prueba independiente.** Interrumpir la preparación antes y después de guardar la biblioteca y antes y después de hacerla visible. Reiniciar dos veces.

1. Una preparación incompleta ofrece reanudar el alta y queda fuera de la lista de bibliotecas utilizables. Si ya se confirmó, se recupera el mismo resultado.
2. Si se pierde el acceso al disco o falla la verificación del contenido solicitado, se ofrece una acción concreta. El perfil previamente seleccionado conserva sus datos y su preferencia.
3. Una biblioteca de procedencia dudosa se conserva para recuperación. Queda prohibido reemplazarla por una vacía como consecuencia de un fallo.

### US3 · Elegir y volver a abrir la biblioteca correcta (P1)

Como titular de varios perfiles locales, quiero reconocerlos y volver a la biblioteca seleccionada al arrancar.

**Prueba independiente.** Preparar dos perfiles con el mismo nombre, seleccionar uno en un arranque sin sesión, cerrar y reabrir dos veces. Intentar abrir la misma biblioteca simultáneamente desde otro proceso.

1. La lista ofrece una forma de distinguir nombres iguales. Solo se puede elegir una combinación de perfil y biblioteca autorizada para la cuenta local.
2. Se recuerda la última selección exitosa. Al arrancar se revalida antes de acceder a sus datos. Si falla, se vuelve a elegir o recuperar, sin activar otra biblioteca por cuenta del usuario.
3. Si la biblioteca está ocupada, se ofrece volver a la instancia activa o reintentar. La segunda instancia no escribe en la biblioteca ni altera la selección. Tras el cierre de la primera puede reintentar.

### Casos límite

Nombre vacío o compuesto por espacios, caracteres de ruta en el nombre, dos solicitudes simultáneas, pérdida de respuesta, equipo sin espacio, registro ilegible, contenido inicial ausente o de otra versión, archivo ausente o incompatible, directorio redirigido y selección anterior revocada. La existencia de archivos residuales por sí sola no concede acceso.

## Requisitos

### Requisitos funcionales

- **FR-001**. Enumerar únicamente los perfiles disponibles de la cuenta del sistema y distinguirlos aun con nombres iguales. Exigir una acción explícita para crearlos y un nombre visible no vacío.
- **FR-002**. Iniciar localmente con biblioteca propia, conservar la procedencia y versión del contenido inicial elegido y admitir la opción vacía explícita. Entrar sin red, cuenta remota ni configuración de IA.
- **FR-003**. Conservar la identidad de cada alta aceptada y su resultado ante reintentos o concurrencia. Detectar un cambio de nombre o contenido en la misma solicitud.
- **FR-004**. Reanudar tras interrupción sin perder datos confirmados. Ofrecer una biblioteca como disponible solo después de verificar su pertenencia, integridad y reapertura.
- **FR-005**. Validar la selección al abrir y al recordar la última biblioteca. Impedir el acceso cruzado antes de mostrar datos. Conservar la selección válida previa si falla una nueva.
- **FR-006**. Garantizar un solo escritor por biblioteca, liberar recursos en el cierre y permitir reintento tras liberación.
- **FR-007**. Distinguir ocupación, acceso denegado, incompatibilidad y recuperación necesaria. Evitar que diagnósticos y respuestas de denegación revelen rutas personales, nombres, material de estudio o existencia de recursos ajenos.

### Entidades clave

**Perfil local** identifica al titular dentro de su cuenta de escritorio. **Biblioteca** reúne su contenido y trabajo. **Alta** vincula una solicitud con un perfil y una biblioteca desde su preparación. **Selección recordada** indica qué biblioteca se intentará reabrir. La autorización se comprueba en cada apertura.

## Criterios de éxito

### Resultados medibles

- **SC-001**. En cada sistema de escritorio admitido, completar en modo desconectado el alta vacía y el recorrido con contenido de control, con cero solicitudes de credenciales o conexiones externas y una siguiente acción correcta en cada caso.
- **SC-002**. Dos solicitudes simultáneas iguales y una repetición tras reiniciar dejan exactamente un perfil y una biblioteca. Una petición distinta con la misma identidad deja cero altas adicionales.
- **SC-003**. Para cada interrupción de US2, dos reinicios conservan todos los datos previos y muestran cero bibliotecas incompletas como disponibles. Tras resolver la causa y reintentar queda una sola alta completa.
- **SC-004**. Con dos perfiles homónimos, dos reaperturas consecutivas recuperan exactamente el par elegido. En todos los casos de selección cruzada, revocada o inválida se observan cero lecturas de contenido ajeno y cero sustituciones automáticas.
- **SC-005**. Dos procesos compitiendo dejan un solo escritor, cero escrituras del perdedor y una apertura exitosa de este tras liberar la biblioteca. Los errores ensayados contienen cero datos privados.

## Supuestos y límites

A cubre el alta, la selección desde una sesión cerrada y la reapertura de la biblioteca, incluida la entrada local. La tarjeta B comprobará el cambio de perfil en caliente, la limpieza del contexto anterior y la recuperación del último bloque aún autorizado sin red. Los perfiles de una misma cuenta organizan el trabajo. El aislamiento entre personas depende de sus cuentas del sistema.

Se propone que el contenido inicial instalado sea una opción versionada y que se pueda empezar explícitamente con una biblioteca vacía. La creación editorial del curso, la experiencia completa de Inicio, importación, restauración, purga y configuración de proveedores pertenecen a otros recorridos. Las pruebas con material sintético acreditan el protocolo y no la disponibilidad de un curso distribuible.
