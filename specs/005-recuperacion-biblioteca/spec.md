# Especificación de QUETZIA-003-C · Recuperación de biblioteca

**Rama** `feat/quetzia-003-c-recuperacion` · **Creada** 2026-12-28 · **Estado** Propuesta para revisión

**Entrada** [Issue #3](https://github.com/MauricioART/quetzia/issues/3) · Recuperación tras fallo y versión desconocida · 4–12 h. Referencias locales autorizadas de Almacenamiento, apartado de migración y copia, y QZ-12.

## Escenarios de uso y pruebas

### US1 · Recuperar mi trabajo tras una interrupción (P1)

Como persona que estudia, quiero reabrir mi biblioteca sin perder el trabajo confirmado ni repetir un envío. Es prioritario porque una actualización puede interrumpirse antes de mostrar el resultado.

**Prueba independiente.** Preparar una biblioteca anterior con una respuesta enviada, decisión, otro borrador, consentimiento revocado y una omisión. Interrumpir la actualización en momentos distintos y comprobar el resultado de cada reapertura.

1. Si la copia falla o queda incompleta, la actualización se detiene antes de cambiar el formato. El original se conserva y la copia incompleta nunca se ofrece como válida.
2. Si ya existe una copia verificada y falla la actualización antes de confirmarse, se conservan la copia y la versión anterior íntegra. Al corregir la causa y volver a abrir, el trabajo reaparece una sola vez.
3. Si la actualización se confirmó y falló la apertura final, volver a abrir reconoce el estado nuevo, incluso si el cierre anterior fue abrupto. No se vuelve a actualizar ni se recupera una versión antigua por encima del trabajo nuevo.

### US2 · Proteger una biblioteca incompatible (P1)

Como titular, quiero saber si debo abrir mi biblioteca con otra versión de la aplicación. Es prioritario evitar que una versión antigua dañe una biblioteca más reciente.

**Prueba independiente.** Intentar abrir dos veces bibliotecas de versión posterior, sin versión válida y con historial contradictorio. Comparar el estado antes y después.

1. Una versión posterior impide acceder a la biblioteca e indica usar una aplicación compatible. No se crea una copia de migración, se rebaja la versión ni se escribe contenido.
2. Una versión ausente o inválida, un archivo ilegible o un historial incoherente impiden la apertura. El resultado indica conservar los archivos para revisión. Nunca se inicializa una biblioteca vacía sobre la existente.
3. Una biblioteca compatible con una política de estudio desconocida conserva esa política y abre con las restricciones de B.

### US3 · Elegir un siguiente paso seguro (P2)

Como responsable de la biblioteca, quiero identificar la acción disponible cuando falla la apertura. Así puedo decidir sin interpretar mensajes internos.

**Prueba independiente.** Provocar contención, un fallo con copia verificada y un intento desde otro perfil. Revisar la indicación y abrir después desde el perfil correcto.

1. Si otra instancia usa la biblioteca, se indica esperar a que termine. Al liberarla se puede reintentar.
2. Si falla la migración se informa si la copia llegó a verificarse en ese intento. Se puede conservar para revisión. Una nueva apertura comprueba el estado actual desde el principio.
3. Un perfil o biblioteca ajenos no obtienen acceso ni datos de copias. Un intento fallido no deja la biblioteca bloqueada por quien falló.

### Casos límite

Un cierre abrupto puede impedir entregar un diagnóstico. Al reiniciar se decide con la biblioteca original, aunque existan varias copias antiguas o parciales. Si el original falta, no se elige una por su fecha. Si persiste el fallo, el sistema espera una nueva decisión explícita y conserva los archivos.

## Requisitos

### Requisitos funcionales

- **FR-001 · US2.** Comprobar compatibilidad antes de permitir escrituras y rechazar una versión futura, ausente o inválida, incluso si el último cambio confirmado aún está separado del archivo principal.
- **FR-002 · US1.** Bloquear otras escrituras durante la actualización y exigir una copia previa consistente y comprobada de la misma biblioteca. Conservar cada copia sin sustituir otras.
- **FR-003 · US1.** Tras un corte, admitir únicamente el estado anterior completo o el nuevo completo. Revalidar al abrir, actualizar solo el estado anterior válido y detenerse ante incoherencias.
- **FR-004 · US1, US2.** Mantener identidad, revisiones, decisiones, borradores, consentimiento, omisiones y metadatos existentes. Reconstruir la vista sin repetir efectos ni deducir revisiones ausentes.
- **FR-005 · US2, US3.** Distinguir espera, reintento tras corregir el problema, necesidad de una versión compatible y conservación para revisión. No restaurar, eliminar ni reemplazar automáticamente.
- **FR-006 · US3.** Comunicar únicamente motivos acotados y el estado comprobado de la copia del intento autorizado. Excluir rutas personales, contenido, identificadores y errores internos de los mensajes.
- **FR-007 · US3.** Mantener el aislamiento entre perfiles y bibliotecas. Liberar los recursos de cada apertura fallida sin interferir con el propietario activo.

### Entidades clave

- **Biblioteca** con identidad, versión, historial y trabajo confirmado.
- **Copia previa** correspondiente a un intento de actualización, con verificación pendiente o completada.
- **Resultado de apertura** con acceso autorizado o indicación de recuperación y evidencia disponible para ese intento.

## Criterios de éxito

### Resultados medibles

- **SC-001 · FR-002, FR-003 y FR-004.** En los cuatro cortes de prueba (copia en preparación, copia verificada, actualización parcial y actualización confirmada), cero pérdidas o duplicados. Tras retirar la causa, la primera apertura y una segunda conservan todos los elementos de QZ-12.
- **SC-002 · FR-001 y FR-004.** El 100 % de los casos incompatibles se rechaza en dos intentos sin alterar lo guardado. Una política desconocida en una biblioteca válida sigue siendo consultable con sus restricciones.
- **SC-003 · FR-005 y FR-006.** Cada fallo controlado da una acción inequívoca. Cero copias incompletas presentadas como verificadas y cero exposiciones de datos privados.
- **SC-004 · FR-002 y FR-007.** En cada ensayo de competencia entra un solo propietario. Tras liberarse o terminar el proceso, el siguiente intento autorizado puede adquirir la biblioteca.

## Supuestos y límites

[QUETZIA-002](https://github.com/MauricioART/quetzia/issues/2) está aceptada. [A](https://github.com/MauricioART/quetzia/pull/63) y [B](https://github.com/MauricioART/quetzia/pull/64) están integradas. C proporciona el resultado que consumirá la aplicación de escritorio y un recorrido de recuperación demostrable sin interfaz gráfica. La selección de biblioteca pertenece a QUETZIA-005 y la restauración completa con reemplazo confirmado a QUETZIA-049. Quedan fuera reparación de archivos dañados, nuevos formatos y garantías ante avería física del dispositivo. No se cierra el paquete con el diseño.
