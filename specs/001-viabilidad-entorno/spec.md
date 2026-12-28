# Especificación de QUETZIA-001-A · Viabilidad del entorno

**Rama** `feat/nexo-001-a-viabilidad`
**Fecha** 2026-12-27
**Estado** Inventario de la tarjeta A aprobado por MauricioART
**Origen** [QUETZIA-001, tarjeta A](https://github.com/MauricioART/quetzia/issues/1)

## Escenarios y pruebas

### US1 · Reproducir la compilación de escritorio (P1)

Como mantenedor, quiero saber qué entorno puedo preparar y repetir en cada plataforma antes de fijar la configuración de desarrollo.

**Prueba independiente.** En un host o runner con acceso confirmado, seguir los pasos desde un entorno limpio, registrar las versiones y compilar y abrir un proyecto de prueba. Si falta acceso o una herramienta, registrar el primer paso bloqueado, su causa y quién puede resolverlo.

### US2 · Evaluar conectores y costes (P2)

Como responsable del producto, quiero decidir con evidencia si la suscripción externa es viable y conocer el coste y la capacidad de los entornos pendientes.

**Prueba independiente.** Contrastar el flujo oficial del proveedor con la situación de Quetzia. Una evaluación favorable exige elegibilidad, autorización, inferencia con cargo al plan correcto y revocación demostradas. Si falta evidencia, registrar el paso pendiente. Confirmar con el responsable las horas disponibles y quién asume los costes.

### Casos límite

- Una compilación en CI deja pendiente la apertura interactiva y cualquier función del plugin que requiera una sesión gráfica.
- Si el conector no es elegible o no se puede probar, el registro debe indicar qué evidencia falta y conservar el estudio local como requisito.

## Requisitos

- **FR-001.** Inventariar plataformas objetivo, acceso real, SDK, herramientas nativas, plugins y licencias. Identificar como candidatas las versiones contrastadas solo en documentación.
- **FR-002.** Registrar revisión, SO, arquitectura, comandos, resultado observado y limitaciones de cada prueba de compilación y apertura.
- **FR-003.** Registrar el estado verificable de la suscripción externa y la persona responsable de resolver cada decisión, coste o carencia de entorno.

## Criterios de éxito

- **SC-001.** Cada plataforma candidata tiene una fila con evidencias de acceso y de compilación o un bloqueo explícito con responsable y siguiente comprobación.
- **SC-002.** Cada dependencia crítica tiene una versión candidata, licencia de origen, fuente y comprobación prevista.
- **SC-003.** La viabilidad de suscripción, el coste de entornos pendientes y la disponibilidad semanal quedan registrados con evidencia o con responsable y acción pendiente.

## Supuestos y alcance

- El issue confirma que QUETZIA-001 carece de dependencias previas. El inventario prepara decisiones de SDK para QUETZIA-002 y pruebas de plataforma para QUETZIA-006.
- El usuario confirmó la matriz de Windows 11 x64, macOS 15 arm64 y Ubuntu 24.04 LTS x64 el 27 de diciembre de 2026.
- MauricioART aprobó como referencia la sección «Reglas operativas» de la guía interna «Guía de integración e implementación», versión 1.0 del 10 de diciembre de 2026. Las versiones verificadas siguen siendo candidatas para la configuración de producto.
- La matriz de credenciales e intercambio portable y la decisión por sistema pertenecen a QUETZIA-001-B.
