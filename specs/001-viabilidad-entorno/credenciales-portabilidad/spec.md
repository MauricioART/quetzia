# Especificación de QUETZIA-001-B · Credenciales, portabilidad y recuperación

**Rama** `docs/quetzia-001-b-matriz` · **Estado** ADR aceptado, verificación en curso
**Origen** [QUETZIA-001, tarjeta B](https://github.com/MauricioART/quetzia/issues/1) · **Responsable** MauricioART
**Entrada verificada** [Inventario de la tarjeta A](../research.md) · **Base** `f1a6e1e`

## Escenarios de usuario y pruebas

### US1 · Usar credenciales locales y seguir estudiando si faltan (P1)

Como usuario, quiero que las credenciales se vinculen a mi perfil y pueda abrir mi biblioteca aunque el almacén seguro esté bloqueado.

**Prueba independiente.** En cada sistema, usar dos perfiles de Quetzia y dos cuentas de escritorio de prueba. Guardar un valor sintético, reiniciar, comprobar el aislamiento y eliminarlo. Repetir con almacén bloqueado o ausente y sin red.

1. Con el almacén disponible, el perfil autorizado conserva acceso a la referencia tras reiniciar. Otro perfil de la app y otra cuenta del SO carecen de acceso a través de las operaciones de Quetzia.
2. Con el almacén indisponible, el estudio local sigue accesible. Si el usuario elige un uso temporal para su propia clave de proveedor, termina al salir o cambiar de perfil.
3. Si falta la credencial de revisión o se revoca, se suspende el intercambio afectado y se conserva la práctica local. Los casos previos conservan su historial.

### US2 · Intercambiar un encargo de revisión con otra cuenta o sistema (P2)

Como titular, quiero enviar solo los datos necesarios a un revisor autorizado y recibir su dictamen sin dar acceso a mi biblioteca.

**Prueba independiente.** Intercambiar solicitud y dictamen con identidades sintéticas en otra cuenta local y en los seis pares de escritorio. Comparar el resultado con el encargo registrado.

1. Con identidades verificadas y un encargo vigente, el destinatario autorizado abre el archivo protegido. El origen solo incorpora el dictamen que coincide con el encargo y la revisión vigente.
2. Un archivo alterado, vencido, revocado o destinado a otra identidad se rechaza sin cambios en la biblioteca. Reimportar un dictamen ya aceptado recupera el resultado previo sin duplicar efectos.
3. Sin revisor o protección disponible, informar la limitación. Una alternativa local solo puede satisfacer el objetivo si su política la admite.

### US3 · Recuperar una biblioteca tras pérdida de equipo o interrupción (P3)

Como titular autorizado, quiero recuperar el historial y el trabajo reanudable sin trasladar secretos ni volver a conceder permisos de forma silenciosa.

**Prueba independiente.** Restaurar una copia sintética en instalaciones limpias, verificar los datos y cortar la operación antes y después del cambio de biblioteca activa.

1. Una copia íntegra recupera los IDs, historial, referencias y borradores autorizados. El destino reconstruye las cachés y solicita configurar las credenciales.
2. Ante copia inválida, versión futura incompatible o perfil ajeno, la biblioteca actual sigue utilizable. Si el titular autoriza reemplazarla, el reinicio selecciona una versión completa, anterior o restaurada.
3. Los derechos y decisiones históricas permanecen trazables. Un encargo abierto requiere volver a comprobar identidad, autorización y vigencia antes de usarlo.

## Requisitos

- **FR-001.** Elegir y justificar almacenamiento local de credenciales por sistema. Distinguir cuenta del SO, perfil de Quetzia, proveedor e identidad de revisión. Evaluar alta, persistencia, cambio de cuenta, revocación y pérdida de acceso.
- **FR-002.** Definir el intercambio portable de revisión con cifrado al destinatario y firma del emisor con herramientas mantenidas. Mantener autorización, vigencia y aceptación bajo control del origen.
- **FR-003.** Definir la copia completa y la restauración por separado del intercambio de revisión y de la exportación curricular. Excluir secretos y limitar los datos al perfil y biblioteca autorizados.
- **FR-004.** Definir qué puede hacer el usuario sin red, proveedor, credencial o revisor, sin registrar validaciones o créditos que no ocurrieron.
- **FR-005.** Registrar para cada sistema la versión, evidencia observada, limitación y prueba pendiente con responsable. La evidencia del inventario A acredita su alcance de prueba.

### Entidades

- **Referencia de credencial.** Identificador opaco ligado al perfil y al propósito. El dato secreto se guarda en el adaptador de plataforma.
- **Encargo y dictamen.** Referencias de origen, alcance, destinatario, estado y vigencia para autorizar una revisión concreta.
- **Copia de biblioteca.** Instantánea de datos autorizados y manifiesto versionado para restablecer una biblioteca.

## Criterios de éxito

- **SC-001.** Tres decisiones candidatas de custodia y recuperación con evidencia verificable o limitación, responsable y próximo ensayo.
- **SC-002.** Matriz con seis rutas dirigidas entre sistemas, tres casos locales y veredicto esperado para destino incorrecto, alteración y repetición.
- **SC-003.** Plan comprobable de copia íntegra, cambio de perfil, pérdida de credencial, corte de restauración y operación local sin red. Identificar el alcance ejecutado.
- **SC-004.** Aprobación del enfoque por MauricioART antes de fijar la configuración de producto o incorporar una dependencia.

## Alcance y supuestos

El paquete carece de dependencias previas. La tarjeta A provee el entorno y tiene aceptación registrada. La implementación de adaptadores, formatos, migraciones y revisión independiente pertenece a incrementos posteriores. Sign in with ChatGPT sigue bloqueado en la investigación de A y no condiciona B. Los documentos internos de diseño se consultan como referencia de la propuesta, su aplicación a B queda sujeta a revisión del responsable.
