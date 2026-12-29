# Plan técnico · QUETZIA-004-B · Despacho local recuperable

**Rama** `feat/quetzia-004-b-despacho` · **Base** [main en fd25187](https://github.com/MauricioART/quetzia/commit/fd25187c6edf6d1bdc90785ffa98bc1797574c7f) · **Fecha** 2026-12-28 · [Issue #4](https://github.com/MauricioART/quetzia/issues/4)

**Estado** El solicitante aprobó la [especificación](spec.md) y este plan en `cfd2062` antes de implementar. El directorio 007 de Spec Kit corresponde a la tarjeta 004-B.

## Resumen

La cola de A guarda los eventos en el mismo archivo que los comandos. B añadirá una marca durable por consumidor y evento. Si el proceso se detiene, cada módulo podrá reconocer los cambios ya aplicados y recuperar su trabajo pendiente. Una espera por una revisión anterior sobrevivirá al cierre y permitirá avanzar a entidades independientes.

La aplicación podrá repetir una entrega. El efecto local y su marca compartirán una confirmación. Cuando otro propietario ejecute el cambio, B reutilizará el contrato de comandos idempotentes de A para recuperar un éxito cuya respuesta se perdió.

## Contexto técnico

| Aspecto | Decisión |
| --- | --- |
| Entorno | Dart 3.14.4, Drift 2.36.0, sqlite3 3.9.4 y test 1.32.0 conforme al manifiesto de almacenamiento y la base de A. |
| Persistencia | SQLite de escritorio, esquema v4, WAL, synchronous FULL, claves externas, una cola de escritura por biblioteca y lector separado. |
| Alcance | Adaptador local y registro de consumidores internos. Reutilizar contratos y dependencias del núcleo aceptados. Productores y consumidores sintéticos para demostrar el protocolo. |
| Coste | Páginas de 1–100, una ventana finita por señal y una transacción breve por efecto. El barrido inicial crece con el historial. Verificar planes de consulta y tiempos con páginas completas de pendientes y confirmados. |
| Seguridad | Autorización vigente por ámbito y propietario, tipos y versiones registrados, motivos de error acotados, datos sintéticos y operación sin red. |
| Validación | TDD en disco sobre Windows x64 y matriz Storage de Ubuntu 24.04 y macOS 15. Verificar núcleo VM/Chrome si se modifica su superficie. |

## Control constitucional

| Principio | Antes del diseño | Tras el diseño |
| --- | --- | --- |
| I · Trazabilidad | #3 aceptado y A integrada mediante #66. | FR-001 a FR-007 y SC-001 a SC-005 trazados en la guía. |
| II · Modularidad | ADR 0003 y puertos tipados. | Consumidores del adaptador con acceso restringido. El núcleo sigue independiente de SQLite. |
| III · Integridad | Cola con identidad y referencias de revisión. | Una marca por consumidor, efecto confirmado, recuperación de predecesora exacta y reintento estable entre propietarios. |
| IV · Privacidad | Biblioteca y actor autorizados en apertura. | Revalidación al consumir, diagnóstico sin contenido privado y recuperación con copia previa. |
| V · Pruebas | La evidencia de A establece el punto de partida. | Casos de corte, concurrencia, esperas, migración y regresión definidos antes de modificar producto. |

El diseño desarrolla el estado de consumo previsto en el ADR 0003. No se proponen excepciones constitucionales. La implementación requiere aprobación humana de especificación y plan, seguida de tareas y análisis de coherencia.

## Estructura del proyecto

### Documentación

[Investigación](research.md) · [Modelo e invariantes](data-model.md) · [Contrato de despacho](contracts/despacho.md) · [Guía de validación](quickstart.md) · [Requisitos](checklists/requirements.md) · [Revisión de integridad](checklists/integridad.md)

### Cambios previstos en packages/quetzia_storage

| Archivo | Responsabilidad |
| --- | --- |
| `lib/src/schema_v4.dart` y `lib/src/migrations.dart` | Añadir entregas, índices, historial y validación desde v1–v3. Mantener los pasos históricos. |
| `lib/quetzia_storage.dart` | Extraer de `_write` la serialización común a comandos y entregas, coordinar apertura, reanudación, cierre y retirada ante fallos. |
| `lib/src/command_writer.dart` | Señalar nuevos eventos tras confirmar sin afectar la devolución de un éxito ni despertar por una repetición. |
| `lib/src/outbox.dart` | Separar lectura de identidad y decodificación según versión. Conservar el contrato de páginas y el aislamiento por evento. |
| `lib/src/dispatch.dart` | Coordinar registro, señales agrupadas, recorrido por ventanas, revalidación y llamadas entre propietarios. |
| `lib/src/delivery_store.dart` | Concentrar transiciones, búsqueda causal y confirmación de efectos con la marca de entrega. |
| `test/dispatch_test.dart` y `test/dispatch_probe.dart` | Ejercitar suscripciones sintéticas, cortes, duplicados, dependencias, permisos y reinicio con el escritor real. |
| `test/migration_test.dart`, `test/recovery_test.dart` y procesos auxiliares | Cubrir archivos previos, copias, catálogo, datos de A y una versión futura solo en WAL. |

## Secuencia y complejidad

1. Preparar archivos sintéticos de origen y pruebas de incompatibilidad. Incorporar v4, comprobar conservación y reapertura antes de añadir el consumo.
2. Integrar el recorrido desde la apertura y la confirmación real de A. Probar US1 con dos consumidores y cortes dentro y fuera del propietario.
3. Implementar US2 con ventanas acotadas, posición independiente de la entrega y recuperación autorizada de revisiones. Ensayar el caso X2, Y1, X1 con páginas de tamaño uno.
4. Completar US3 con versiones desconocidas, revocación, errores y cierre concurrente. Repetir la matriz de A y solicitar revisión de B con evidencia.

El barrido por ventanas favorece una recuperación comprobable sin mantener un cursor persistido adicional. Las cadenas largas en orden inverso pueden requerir varias pasadas. Medir este caso antes de proponer una optimización. La aceptación de todo #4 requiere evidencia integrada de A y B.
