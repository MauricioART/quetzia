# Investigación inicial · QUETZIA-003-A

## Evidencia disponible

- **Dependencia.** QUETZIA-002 se cerró como completada. A y B se integraron en los PR #61 y #62. Sobre `main` en `56b6b66` se verificaron 16 casos en Dart VM y los mismos 16 en Chrome. [Cierre de QUETZIA-002](https://github.com/MauricioART/quetzia/issues/2) · [Evidencia versionada](../002-nucleo-dart/paridad-dependencias/evidence.md)
- **Versiones candidatas.** QUETZIA-001-A registró Dart 3.14.4, Drift 2.36.0 y `sqlite3` 3.9.4. Su prueba reabrió archivos SQLite en los destinos de escritorio. El adaptador de A requiere sus propias pruebas de integridad, concurrencia y reapertura. [Viabilidad de entorno y licencias](../001-viabilidad-entorno/research.md#versiones-y-licencias-candidatas)
- **Puertos existentes.** `ReadPort` usa contexto de consulta. `DurableCommandPort` recibe metadatos y una actualización incluye la revisión esperada. La implementación del protocolo transaccional pertenece a QUETZIA-004. [Contrato de puertos](../002-nucleo-dart/contracts/local-ports.md)
- **Continuidad de datos.** El ADR de portabilidad establece custodia de secretos en el almacén de la cuenta y restauración con validación antes de activar otra biblioteca. Sirve de referencia para C y QUETZIA-049. [ADR 0002](../../docs/adr/0002-credenciales-y-portabilidad.md)

## Decisiones para revisión

| Decisión | Propuesta y fundamento |
| --- | --- |
| Ubicación de SQLite | Adaptador separado, con dependencias hacia los contratos. Los dos paquetes de QUETZIA-002 conservan el árbol de producción registrado. |
| Alcance del esquema | El [diccionario propuesto](data-model.md) cubre ocho tablas. Reconstruir la vista desde los registros permite descartar la caché en memoria sin mantener una segunda copia persistente. Contar ventanas únicas permite detectar duplicados en QZ-12. |
| Exclusión de escritores | Una cola ordena escrituras dentro del proceso. El bloqueo exclusivo por biblioteca coordina instancias distintas. WAL permite comprobar las lecturas concurrentes. La [guía](quickstart.md) prueba estas tres propiedades por separado. |
| Límite de evolución | B migra identificadores preservando revisiones desconocidas. C ensaya una copia previa, el fallo recuperable y la detección de versiones futuras antes de escribir. A documenta la versión inicial y sus invariantes. |

[Inicio de la tarjeta y solicitud de revisión](https://github.com/MauricioART/quetzia/issues/3#issuecomment-8143186694)
