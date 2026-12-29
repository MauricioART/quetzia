# Plan técnico · QUETZIA-005-A · Perfil local y biblioteca inicial

**Rama** `feat/quetzia-005-a-perfil-local` · **Fecha** 2026-12-29 · **Base** [edbabd3](https://github.com/MauricioART/quetzia/commit/edbabd3cc1bfec18c5850cdcbfe20171c77c4a3b) · [Especificación](spec.md) · [Issue #5](https://github.com/MauricioART/quetzia/issues/5)

**Estado** Aprobado para implementación en la revisión b697a0d. Spec Kit asignó el directorio 008 a la tarjeta 005-A, estimada en 12–16 horas.

## Resumen

La plataforma conservará un registro por cuenta del sistema para localizar perfiles, reanudar altas y recordar la última selección. Cada alta reserva identidades antes de crear su biblioteca. El usuario podrá retomar una preparación interrumpida aunque la interfaz haya perdido la solicitud original. La biblioteca aparece en el selector después de validar su archivo en destino. El arranque revalida la selección y entrega una sesión local sin exigir IA.

## Contexto técnico

| Aspecto | Propuesta |
| --- | --- |
| Base existente | Dart 3.14.4 y [quetzia_storage 0.4.0](../../packages/quetzia_storage/pubspec.yaml) con Drift 2.36.0, sqlite3 3.9.4, path y test 1.32.0. Reutilizar el reloj, los identificadores y los errores de #2. |
| Escritorio | Windows, macOS y Linux en cuenta estándar, raíz privada y disco local. Un coordinador por cuenta en el isolate de almacenamiento. El adaptador de directorios se inyecta desde el host. |
| Persistencia | Registro mínimo SQLite v1 en la raíz, independiente del esquema de biblioteca v4. Claves externas e integridad verificadas, confirmación durable y pasos cortos. La biblioteca conserva sus migraciones, WAL y bloqueo. |
| Alcance | Una biblioteca inicial por alta. El selector admite los pares disponibles. Una sesión activa por coordinador. Reapertura al arrancar y cierre explícito. |
| Coste | Listar desde el registro sin recorrer árboles ni abrir cada biblioteca. Medir arranques frío y caliente con 1 y 100 perfiles sintéticos y documentar host y volumen. Sin umbral de latencia inventado. |
| Pruebas | TDD en disco con reloj fijo, IDs controlados, cortes de proceso, autorización revocable y competencia entre procesos. Verificar adaptadores y recorrido sin red en los tres hosts. |

## Control constitucional

| Principio | Punto de partida | Decisión y evidencia exigida |
| --- | --- | --- |
| I · Trazabilidad | #3 aceptado, #4 integrado y primera tarjeta de #5 coordinada. | FR-001 a FR-007 trazados a SC-001 a SC-005 en la [guía](quickstart.md). La aprobación de A no completa B. |
| II · Modularidad | El núcleo Dart opera con puertos. | La coordinación, el registro y las rutas viven en el adaptador. La composición de escritorio aporta la raíz y el catálogo. Mantener los contratos de apertura existentes. |
| III · Integridad | #3 protege una base, #4 protege comandos por biblioteca. | Identidad de alta durable antes de la apertura, reconciliación explícita entre archivos, recibos y ensayos de corte. |
| IV · Privacidad | La cuenta del sistema delimita la raíz. | Verificar ámbito antes de mostrar información y en cada activación. Probar rutas redirigidas, revocación y diagnósticos con centinelas sintéticos. |
| V · Evidencia | El adaptador permite pruebas reales de disco. | Reproducir primero los fallos de creación, ejecutar regresión de #3 y #4 y distinguir escenarios de control de las pruebas del host. |

La revisión del diseño no requiere excepciones constitucionales. El solicitante aprobó la especificación y el plan antes de la implementación. Las [tareas](tasks.md) vinculan las pruebas a cada historia.

## Estructura del proyecto

[Investigación](research.md) · [Modelo](data-model.md) · [Contrato](contracts/perfiles.md) · [Validación](quickstart.md) · [Calidad](checklists/requirements.md) · [Revisión de recuperación y acceso](checklists/recuperacion.md)

Rutas previstas dentro de `packages/quetzia_storage` para la implementación posterior.

| Punto de cambio | Responsabilidad |
| --- | --- |
| `lib/src/profile_registry.dart` | Inicializar y comprobar el catálogo, registrar altas y preferencias en transacciones breves y excluir cambios incompatibles. |
| `lib/src/library_paths.dart` | Resolver destinos canónicos desde la raíz confiable, verificar componentes y promover preparaciones cerradas sin reemplazar archivos. |
| `lib/src/profile_coordinator.dart` | Implementar listado, alta, recuperación, selección, reapertura y cierre. Vincular la fuente inicial versionada y la autorización local. |
| `lib/quetzia_storage.dart` | Preservar el archivo al confirmar o al quedar incierta la creación y diferir el despacho en aperturas provisionales. Mantener el inicio automático normal de #4. |
| `test/profile_registry_test.dart`, `test/profile_lifecycle_test.dart` y `test/profile_probe.dart` | Verificar catálogo y compatibilidad, flujos por cuenta, cortes y contención entre procesos con la apertura real. |

## Orden de implementación y complejidad

1. **US1.** Fijar el contrato de raíz, catálogo inicial y permisos. Registrar una operación con IDs estables. Probar el modo vacío y la fuente instalada de control antes de exponer la sesión.
2. **US2.** Reproducir el fallo entre confirmación y lector. Limitar la limpieza automática a creaciones propias con fallo previo a la confirmación y reversión comprobada. Si la confirmación es incierta, conservar y revalidar. Ejecutar la tabla de cortes y verificar que el registro nunca apunte a una preparación parcial como utilizable.
3. **US3.** Conectar la apertura normal, bloqueo, preferencia, despacho y cierre. Probar dos perfiles, dos procesos y errores de ámbito. Entregar a B el contrato de sesión y los límites de reanudación.

El registro evita adoptar archivos por descubrimiento. El coste adicional es reconciliar preparación, directorio definitivo y selección al reiniciar. Se propone guardar las tres fases en la propia fila de alta. Mantener el bloqueo del registro fuera de la vida de la sesión y adquirirlo siempre antes del de biblioteca durante una transición.

**Límite comprobable.** La base actual carece de una aplicación de escritorio integrada y de un curso distribuible. El diseño deja sus entradas explícitas. El recorrido con una raíz temporal y contenido sintético permite validar el protocolo de almacenamiento. Para acreditar el arranque real faltará observar el adaptador de cada host y la entrega del contenido instalado. La selección de rutas y la fuente de contenido se revisarán al aprobar el plan.
