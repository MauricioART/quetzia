# Especificación de funcionalidad · Núcleo Dart y puertos sin plataforma

**Rama** `feat/quetzia-002-a-nucleo-dart`

**Creada** 2026-12-28 (UTC)

**Estado** Implementada y verificada localmente

**Entrada** [QUETZIA-002-A, issue #2](https://github.com/MauricioART/quetzia/issues/2) · Núcleo Dart y puertos sin plataforma.

## Escenarios de uso y pruebas

### Historia 1 · Consumir contratos comunes (P1)

Quien desarrolla un módulo puede compartir identificadores, referencias, resultados y contexto con otro módulo mediante una interfaz que también puede usar en pruebas sin infraestructura.

**Prueba independiente**. Construir valores sintéticos y consumir el contrato público desde una prueba de otro paquete.

1. **Dado** un conjunto de identificadores y revisiones sintéticos, **cuando** el consumidor intercambia una referencia, **entonces** puede distinguir tanto su clase de identidad como la revisión exacta.
2. **Dada** una operación válida o un fallo esperado, **cuando** el consumidor lee el resultado, **entonces** dispone respectivamente del valor y posibles avisos o del código, mensaje y detalles del error.
3. **Dada** la misma lectura, alcance e instante fijo, **cuando** el consumidor repite la prueba, **entonces** observa el mismo resultado y las mismas referencias.
4. **Dados** dos valores situados justo por debajo y exactamente en un umbral, **cuando** el consumidor usa la comparación común, **entonces** la decisión distingue ambos valores antes del redondeo de presentación.

### Historia 2 · Separar consultas de cambios durables (P1)

Quien integra un módulo puede consultar una vista o pedir un cambio durable con requisitos de entrada explícitos para cada operación.

**Prueba independiente**. Invocar ambos puertos con implementaciones de prueba y verificar qué datos acepta cada uno.

1. **Dada** una consulta actual o histórica, **cuando** se solicita una vista, **entonces** el puerto recibe biblioteca, contexto, instante UTC y perfil cuando procede. Una consulta histórica de desempeño fija además el punto del historial pertinente.
2. **Dada** una solicitud de modificación de un recurso existente, **cuando** se prepara el comando, **entonces** el puerto recibe la biblioteca, el actor, la identidad de operación y la revisión esperada.
3. **Dados** un conflicto de revisión y otro de idempotencia, **cuando** el consumidor inspecciona cada error de prueba, **entonces** puede distinguir las causas por sus códigos.

### Casos límite

- Una consulta de alcance de biblioteca puede carecer de perfil. La consulta histórica de desempeño necesita además el punto de registro; un cursor de paginación mantiene la consulta y su revisión.
- La creación de un recurso puede carecer de revisión esperada. La actualización de uno existente debe identificar la revisión que el solicitante pretende modificar.
- Una página final puede estar vacía y carecer de cursor. El consumidor conserva la indicación de truncamiento y las referencias de origen aportadas.
- Las pruebas de reloj y fechas usan instantes sintéticos reproducibles y pueden ejecutarse con la red desconectada una vez resueltas las dependencias de prueba.
- Una medición sin denominador positivo carece de una comparación válida. El contrato distingue ese caso de un resultado por debajo del umbral.

## Requisitos

- **FR-001**. El núcleo DEBE ofrecer contratos Dart compartidos sin dependencias de ejecución de Flutter, Drift, FFI, E/S, APIs del navegador ni plugins.
- **FR-002**. Los contratos compartidos DEBEN representar IDs locales, referencias a revisión, resultados con éxito o error explícito y paginación. Los errores de revisión e idempotencia DEBEN tener códigos distintos.
- **FR-003**. El puerto de lectura DEBE recibir alcance, contexto, instante de referencia UTC y tipo de vista. Una consulta histórica de desempeño DEBE poder fijar el punto de registro. El contrato de lectura DEBE conservar razones y revisiones de origen cuando correspondan.
- **FR-004**. El puerto de comando durable DEBE identificar biblioteca, actor y operación y exigir revisión esperada al modificar un recurso existente. La identidad de la operación está acotada por la biblioteca y el actor.
- **FR-005**. El núcleo DEBE admitir un reloj inyectado. Las pruebas del contrato DEBEN fijar los datos y el instante, con los mismos resultados esperados en VM y Chrome.
- **FR-006**. La tarjeta DEBE dejar comandos reproducibles de resolución, formato, análisis y pruebas del núcleo. La evidencia registra revisión, SDK, entorno y resultado de cada comprobación de A.
- **FR-007**. El núcleo DEBE proporcionar la comparación común de una medición exacta con un umbral, conforme al contrato numérico de Mastery §5. La igualdad satisface el umbral y la comparación precede al redondeo de presentación.

### Entidades clave

- **Contexto de consulta**. Alcance, instante de referencia y clase de vista de una operación de lectura.
- **Metadatos de comando**. Identidad del actor y de la operación dentro de una biblioteca, con la revisión esperada aplicable.
- **Identificadores y referencias**. Identidad de una entidad y, cuando procede, su revisión exacta.
- **Resultado y página**. Salidas que conservan avisos, fallos explícitos, paginación y procedencia cuando correspondan.

## Criterios de éxito

- **SC-001**. El consumidor sintético puede verificar en una sola suite los contratos de FR-002 a FR-005 y FR-007, distinguir lecturas, creaciones y actualizaciones y comprobar los dos lados de un umbral y su igualdad.
- **SC-002**. El paquete de contratos tiene cero dependencias de ejecución externas y la revisión del incremento comprueba que sus importaciones y firmas públicas respetan FR-001.
- **SC-003**. El mismo conjunto de pruebas de contratos termina con todos los casos aprobados en VM y Chrome. La ejecución registra versión de SDK, navegador y revisión.
- **SC-004**. Una segunda ejecución desde los manifiestos y las instrucciones del incremento puede repetir la resolución, las comprobaciones de formato y análisis y la suite.

## Dependencias y alcance

- [QUETZIA-001](https://github.com/MauricioART/quetzia/issues/1) se cerró con aceptación de ambas tarjetas. Las evidencias llegaron a `main` mediante [#59](https://github.com/MauricioART/quetzia/pull/59) y [#60](https://github.com/MauricioART/quetzia/pull/60). El checkout parte de `87057f4`.
- Referencias locales de diseño consultadas. Diseño técnico, secciones Núcleo reutilizable y Ensamblado del MVP de escritorio. Interacciones del sistema §2. Modelo de conocimiento, KM-023. Guía de integración, contrato común. Mastery §5. Backlog MVP §14.
- La suite de A verifica los contratos comunes. QUETZIA-002-B entrega la verificación integrada de operaciones de umbral y orden exactos y el control del árbol de dependencias. QUETZIA-004 materializa persistencia, autorización antes de recuperar un resultado previo y tratamiento transaccional de reintentos.
