# Especificación de QUETZIA-003-A · Esquema base y separación de estados

**Rama** `feat/quetzia-003-a-esquema-base` · **Base** `56b6b66` · **Fecha** 2026-12-28 UTC

**Estado** Borrador para revisión.

**Origen** [Issue #3, tarjeta A](https://github.com/MauricioART/quetzia/issues/3) · [Coordinación con MauricioART](https://github.com/MauricioART/quetzia/issues/3#issuecomment-8143186694)

## Escenarios de aceptación

### US1 · Abrir y reabrir una biblioteca local (P1)

Como usuario de escritorio, puedo guardar trabajo en mi biblioteca y recuperarlo tras cerrar Quetzia.

1. Dada una biblioteca nueva, cuando se crea el almacenamiento y después se vuelve a abrir, se reconoce la misma versión de esquema y se recuperan los registros guardados.
2. Dadas dos bibliotecas en ámbitos de perfil distintos, cuando se leen desde sus respectivos repositorios, cada una devuelve exclusivamente los registros de su ámbito.
3. Dado un registro con una relación obligatoria, cuando se intenta guardar con una referencia inexistente, se rechaza la escritura y se preserva el estado previo.

### US2 · Reconstruir una vista sin alterar trabajo ni hechos (P1)

Como estudiante, puedo volver a una biblioteca aunque se haya descartado su caché y conservar el trabajo guardado y las decisiones confirmadas.

1. Dada una biblioteca sintética con una respuesta confirmada, su decisión, un borrador distinto, un consentimiento, una omisión de agenda contabilizada y una caché de vista, cuando se descarta la caché y se cierra y reabre la biblioteca, se recuperan los hechos y el borrador con los mismos valores y versiones.
2. Cuando se reconstruye la vista con los registros de origen, el envío previo sigue registrado una sola vez, el contador conserva su valor y la reconstrucción no agrega historial de navegación.

### US3 · Coordinar accesos durante la escritura (P2)

Como responsable de la persistencia, puedo iniciar lecturas durante una escritura sin ver cambios parciales y detectar una contención que requiera reintento.

1. Dadas dos escrituras solicitadas para la misma biblioteca, ambas pasan por un único escritor autorizado, que completa cada transacción antes de iniciar la siguiente.
2. Dado un lector durante una transacción, cuando consulta antes de su confirmación, ve un estado previamente confirmado. Una nueva lectura ve el cambio después del commit.
3. Si el almacenamiento sigue ocupado después de una espera acotada, devuelve un fallo recuperable y la operación puede reintentarse sin registros parciales.

## Requisitos funcionales

- **FR-001.** Establecer una versión inicial de almacenamiento persistente por perfil y biblioteca. Exponer lecturas y escrituras iniciales mediante un adaptador que conserve la separación de puertos de QUETZIA-002.
- **FR-002.** Definir columnas, claves primarias, referencias, restricciones e índices explícitos para las entidades que cubra A. Aplicar la integridad referencial en cada conexión.
- **FR-003.** Separar hechos críticos, trabajo reanudable y caché descartable. Conservar identidad, versión y procedencia según corresponda a cada registro durable. Descartar o reconstruir la caché preserva el trabajo, los hechos y sus efectos.
- **FR-004.** Abrir SQLite en disco local con WAL y un único escritor por biblioteca. Proporcionar acceso de lectura a datos confirmados y un resultado recuperable ante contención persistente.
- **FR-005.** Conservar el límite del núcleo y de los contratos Dart establecido en QUETZIA-002. Las dependencias nativas se ubican en el adaptador.
- **FR-006.** La verificación de A usa bibliotecas y registros sintéticos. Registra plataforma, revisión, versiones, comandos y resultados.

## Entidades y alcance

- **Biblioteca local.** Ámbito de perfil y biblioteca, con su propia versión de esquema y ciclo de apertura.
- **Hecho crítico.** Resultado confirmado o decisión con identidad y procedencia, como una respuesta enviada o un consentimiento.
- **Trabajo reanudable.** Estado durable y versionado necesario para continuar el trabajo, como un borrador.
- **Caché descartable.** Datos derivados de una vista, reconstruibles a partir de sus fuentes.
- **Registro que preserva un efecto.** Estado durable como una omisión contabilizada que la reconstrucción de la vista debe conservar.

La tarjeta B cubre la migración histórica de versiones e identificadores de selector de política. La tarjeta C cubre el ensayo de copia previa, recuperación tras fallo y rechazo ante una versión futura. QUETZIA-004 cubre el protocolo transaccional de comandos durables y entrega de eventos. QUETZIA-049 cubre la restauración portable completa. El recorrido de A cubre el descarte y la reapertura con la versión inicial.

## Criterios de éxito

- **SC-001.** Dos bibliotecas sintéticas se crean y reabren con sus registros y versión inicial. El catálogo observado concuerda con el modelo aprobado y la prueba rechaza una referencia inválida.
- **SC-002.** En el recorrido representativo de QZ-12, se reconstruye la vista, se conserva un solo envío confirmado y coinciden el borrador, la decisión, el consentimiento y el contador antes y después de reabrir.
- **SC-003.** Se verifica el modo WAL sobre un archivo real, la serialización de al menos dos escrituras en la misma biblioteca, la lectura de estado confirmado y el resultado recuperable de la prueba de contención.
- **SC-004.** El árbol de dependencias de producción de los paquetes de QUETZIA-002 conserva su límite. Sus pruebas de paridad siguen pasando en VM y Chrome.

## Dependencia y revisión

[QUETZIA-002](https://github.com/MauricioART/quetzia/issues/2) está cerrada como completada. Sus tarjetas se integraron mediante [#61](https://github.com/MauricioART/quetzia/pull/61) y [#62](https://github.com/MauricioART/quetzia/pull/62). La [evidencia de paridad](../002-nucleo-dart/paridad-dependencias/evidence.md) corresponde al árbol integrado.

MauricioART debe confirmar la referencia autorizada de Almacenamiento y QZ-12 y revisar el alcance del esquema inicial, la especificación y el plan. Los escenarios del borrador concretan el criterio del issue para esa revisión.
