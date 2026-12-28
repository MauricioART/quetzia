# Plan de implementación · QUETZIA-003-A

**Estado** Borrador para revisión.

**Rama** `feat/quetzia-003-a-esquema-base` · **Base** `56b6b66`

[Especificación](spec.md) · [Investigación](research.md) · [Lista de requisitos](checklists/requirements.md)

## Contexto técnico

| Aspecto | Propuesta para revisión |
| --- | --- |
| Adaptador | Paquete Dart para VM en `packages/quetzia_storage`. Usa los tipos de `quetzia_contracts` y el núcleo solo cuando necesite una regla de dominio existente. |
| Base local | SQLite en disco, una base por perfil y biblioteca. Drift 2.36.0 y `sqlite3` 3.9.4 son candidatos respaldados por la prueba de viabilidad. La incorporación y las versiones del paquete requieren revisión. |
| Integridad | Crear la versión inicial en una transacción. Declarar columnas, claves, FKs e índices desde el diccionario aprobado. Habilitar FKs en cada conexión y verificar el catálogo real. |
| Concurrencia | WAL y `synchronous=FULL` en el adaptador nativo. Un propietario de escritura por biblioteca. Las solicitudes concurrentes pasan por el escritor. La contención externa tiene espera acotada y resultado recuperable. |
| Verificación | Pruebas Dart sobre archivos temporales y datos sintéticos en VM. Regresión de ambos paquetes existentes, incluida la paridad VM/Chrome. Registrar la evidencia por entorno ejecutado. |

## Modelo inicial propuesto

| Grupo | Identidad y relaciones que debe cubrir A | Verificación |
| --- | --- | --- |
| Versión de esquema | Registro inicial con versión, huella, fecha y versión de aplicación según el diseño a confirmar. Las tarjetas B y C utilizarán esta frontera de versión. | Crear, reabrir y consultar la misma versión. |
| Hechos críticos | Registros representativos de envío confirmado, decisión y consentimiento. Conservar identidad y la procedencia o revisión que corresponda a cada hecho. Las referencias históricas conservan el destino. | Unicidad y FKs válidas. Eliminar la caché preserva los registros. |
| Trabajo reanudable y estado durable | Borrador versionado relacionado con su entidad propietaria y estado de agenda que conserva la omisión contabilizada. | Reapertura con los mismos valores y versiones, sin repetir el efecto de un envío. |
| Caché | Vista derivada con ámbito y revisión de origen. Un dato descartable puede residir en memoria. Si se prueba una caché persistente, sus dependencias de borrado se limitan a sus propios derivados. | Purgar, reabrir y reconstruir la vista desde sus fuentes. |

El [modelo de datos](data-model.md) define ocho tablas y una caché en memoria. El [contrato local](contracts/local-storage.md) concreta la consulta de estado, la escritura de borradores y el acceso exclusivo por biblioteca. La [guía de verificación](quickstart.md) describe las pruebas propuestas. En esta fase los datos privados se representan mediante referencias sintéticas. La comprobación de continuidad cubre la referencia y la versión del borrador.

## Secuencia propuesta

1. Confirmar las referencias autorizadas y revisar con MauricioART el alcance, el diseño y las dependencias propuestas.
2. Convertir los escenarios de la guía en tareas de prueba y revisar su trazabilidad con Spec Kit antes de escribir código.
3. Probar en rojo la apertura, reapertura, separación de bibliotecas e integridad. Implementar la creación transaccional del esquema y los repositorios mínimos para que pasen.
4. Probar descarte y reconstrucción del recorrido QZ-12 de A, contrastando los registros antes y después del reinicio.
5. Con dos conexiones sobre un archivo temporal, verificar WAL, visibilidad de datos confirmados y contención. Probar por separado que dos solicitudes para la misma biblioteca pasan por un solo escritor.
6. Ejecutar formato, análisis, pruebas del adaptador, regresión de QUETZIA-002 y `python scripts/validate.py`. Registrar revisión, entorno y resultados antes de proponer la aceptación de A.

## Revisión constitucional

- **I. Trazabilidad.** La especificación vincula la tarjeta y la evidencia de su dependencia. La referencia normativa del diccionario está pendiente de confirmación.
- **II. Límites.** Los repositorios nativos se mantienen en el adaptador. El núcleo y los contratos conservan su ejecución independiente.
- **III. Integridad.** Se verifican relaciones, procedencia y conservación de estados durables ante descarte de la caché y reapertura.
- **IV. Privacidad.** Pruebas con archivos temporales y registros sintéticos por biblioteca. La recuperación tras fallo de migración se verifica en C.
- **V. Evidencia.** Pruebas de integridad y concurrencia en SQLite real, regresión de paridad y registro de los resultados observados.

La aprobación de la especificación y el plan está pendiente. El resultado de las pruebas de QUETZIA-001/002 respalda los candidatos y la línea base de trabajo.
