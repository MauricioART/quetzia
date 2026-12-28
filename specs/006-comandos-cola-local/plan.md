# Plan técnico · QUETZIA-004-A · Confirmación de comandos y cola local

**Rama Git** `feat/quetzia-004-a-comandos` · **Base** [main en e4f4a15](https://github.com/MauricioART/quetzia/commit/e4f4a156f8409ceb03b386f1bd005b4629ffe127) · **Fecha** 2026-12-28 · [Especificación](spec.md) · [Issue #4](https://github.com/MauricioART/quetzia/issues/4)

**Estado** El solicitante aprobó la especificación y el plan en `6e3c599`. Ver [evidencia de ejecución](evidence.md). `006` es el número de directorio de Spec Kit.

## Resumen

Extender el escritor de la biblioteca para que un guardado de borrador o registro de políticas confirme el cambio y su recibo en la misma transacción. Si el propietario declara eventos recuperables, se confirman junto con ambos. Un reintento autorizado obtiene el resultado inicial incluso si la revisión vigente avanzó. La cola se lee en orden y conserva los eventos después de un cierre.

El [contrato](contracts/comandos.md) fija la identidad, la precedencia de errores y la lectura para B. El [modelo](data-model.md) especifica la actualización a v3. No se crea una regla de negocio de evaluación o activación para producir eventos. Se ensaya la escritura con eventos mediante un propietario sintético que usa la misma ruta interna.

## Contexto técnico

| Aspecto | Decisión |
| --- | --- |
| Plataforma | Bibliotecas Dart de escritorio, SQLite local por perfil y biblioteca, un escritor y lector separado. Windows x64 local. Matriz Storage de Ubuntu 24.04 y macOS 15 al cambiar paquetes. |
| Versiones comprobadas | Dart 3.14.4, Drift 2.36.0, sqlite3 3.9.4 y test 1.32.0. Reutilizar crypto y los lockfiles de main. |
| Persistencia | v3 aditiva, copia del origen, WAL, synchronous FULL, claves externas y espera acotada existentes. Mantener las sumas de v1 y v2. |
| Carga | Dos puertos durables. Mantener los límites de lotes existentes. Huella lineal en los bytes tras ordenar mapas. Búsqueda indexada por clave y páginas por posición. Verificar el plan de consulta y medir la espera sin inventar un objetivo de latencia. |
| Privacidad | Ámbito abierto por el coordinador autorizado. Ninguna dependencia de red o IA. Sin cuerpos, credenciales ni referencias privadas en cola, logs o evidencia. |
| Pruebas | Dart test en VM y Chrome para el núcleo. SQLite real, reloj controlado, datos sintéticos y procesos hijos en almacenamiento. [Guía y evidencia inicial](quickstart.md). |

## Control constitucional

| Principio | Antes de diseñar | Tras el diseño |
| --- | --- | --- |
| I · Trazabilidad | #3 aceptado. A disponible y coordinada. Referencias autorizadas. | US1–US3 y FR-001 a FR-006 se vinculan a SC-001 a SC-004 en la guía. Se reserva a B el despacho. |
| II · Modularidad | Contratos de 002 y dos implementaciones durables. | Firmas compatibles, serializador puro compartido, resumen y persistencia en el adaptador. Se documenta la decisión transversal en el [ADR 0003](../../docs/adr/0003-identidad-comandos.md). |
| III · Integridad | v2 y recuperación de 003 aceptadas. | Recibo histórico, orden por secuencia y una sola confirmación. Sin reconstruir hechos ni selectores. |
| IV · Privacidad | La biblioteca y el actor se validan al escribir. | Verificar pertenencia antes de consultar el recibo y limitar el contenido de eventos y errores. |
| V · Evidencia | Línea base ejecutada en Windows. | Pruebas negativas y cortes definidos para cada historia. Aprobación y ejecución local registradas en la evidencia. |

Sin excepciones propuestas. La constitución exige aprobación de especificación y plan antes del cambio sustantivo. Tras la revisión, preparar tareas con pruebas primero y analizar la coherencia antes de programar.

## Estructura del proyecto

### Documentación

En `specs/006-comandos-cola-local/` se conservan la [especificación](spec.md), [calidad de requisitos](checklists/requirements.md), [decisiones y alternativas](research.md), [modelo](data-model.md), [contrato](contracts/comandos.md), [guía](quickstart.md) y [preguntas de revisión](checklists/integridad.md).

### Archivos previstos en packages/

| Área | Cambio previsto |
| --- | --- |
| `quetzia_core/lib/src/command_encoding.dart` y `lib/quetzia_core.dart` | Exponer codificación determinista, sin Drift, IO ni dependencias nuevas. Vectores en `test/command_encoding_test.dart`. |
| `quetzia_storage/lib/src/schema_v3.dart`, `migrations.dart` y `lib/quetzia_storage.dart` | Catálogo acumulado, apertura y migración por etapas. Referenciar constantes históricas con prefijo y hacer que el salto de políticas fije la versión 2. |
| `quetzia_storage/lib/src/command_writer.dart` | Componente interno que recibe el escritor ya serializado, autorización, solicitud congelada, códec y función del propietario. Controla transacción, recibos y eventos. No expone la base a clientes. |
| `quetzia_storage/lib/quetzia_storage.dart` y `lib/src/policy_repository.dart` | Separar comprobaciones de acceso de las reglas de modificación. Adaptar los dos puertos al mismo escritor. Conservar la normalización y la semántica de conflictos de políticas. |
| `quetzia_storage/lib/src/outbox.dart` | Inserción ordenada y consulta interna paginada de sobres por ámbito. Sin confirmación de entrega. |
| `quetzia_storage/test/` | Añadir pruebas de comandos, cola y proceso hijo. Ampliar migración, recuperación y políticas. Mantener aserciones de revisión mediante claves nuevas donde proceda. |

## Secuencia propuesta

1. **Compatibilidad (US3).** Escribir casos fallidos de alta, actualización desde v1/v2, corte y v4 en WAL. Introducir v3 sin tocar los textos SQL anteriores. Validar la copia contra la versión de origen y comprobar doble apertura.
2. **Identidad y repetición (US1).** Fijar vectores y pruebas de ambos puertos, incluidas denegación, concurrencia y revisión antigua. Introducir la codificación y los recibos. Probar que un rechazo posterior a una escritura provisional revierte y deja libre la clave.
3. **Atomicidad y lectura (US2).** Forzar fallos y terminaciones de proceso en cada frontera. Insertar los eventos del propietario en la misma transacción que el recibo. Probar páginas y aislar la lectura del estado de entrega.
4. **Revisión.** Repetir la matriz de la guía, registrar revisiones y entornos, contrastar diffs y transferir a B el contrato versionado. Revalidar #4 y #3 en GitHub antes de solicitar integración. Mantener #4 abierto.

## Coste y límites

Dos tablas persistentes y un códec por tipo son suficientes para A. El historial crece con las operaciones y los avisos. Eliminar recibos o eventos sin un criterio de retención aprobado rompería la recuperación. Se excluyen purga, servicio de entrega, nuevos eventos de negocio y cambios de interfaz.
