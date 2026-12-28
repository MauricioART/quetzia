# Investigación · QUETZIA-003-B

## Hallazgos y decisiones propuestas

| Hallazgo | Decisión y fundamento |
| --- | --- |
| A tiene ocho tablas y ningún registro Mastery. plan_window_outcome.policy_version pertenece a agenda. | Conservar v1 exactamente y crear dos tablas Mastery vacías en v2. Los fixtures de adaptación de política son metadatos sintéticos y usan el modelo nuevo. |
| El código de apertura y el ejecutor lector fijan versión 1. | Centralizar la versión actual y mantener el checksum original de v1. Cambiar ambos puntos al completar el paso de migración. |
| P02 §4.1 exige mantener 2.0 para revisiones anteriores identificadas, publicar criterios nuevos con 2.1 y devolver configuración pendiente si falta versión. | Resolver solo por selector explícito o entrada exacta de revisión autorizada. El registro de producción empieza vacío, porque el repositorio no aporta correspondencias históricas reales. |
| Almacenamiento exige VACUUM INTO antes del cambio. | Ejecutar copia fuera de transacción y con el bloqueo retenido. Validar la copia antes de tocar el esquema. El fallo deja la biblioteca previa disponible para un reintento. |
| Las ocho tablas originales ya tienen pruebas de integridad y exclusión. | Reutilizar la suite y el coordinador de biblioteca. Introducir pruebas específicas sobre un v1 creado con el DDL original congelado. |

## Alternativas evaluadas

Elegir un selector por modo o fecha no permite demostrar la revisión original y contradice el criterio del issue. Insertar políticas ficticias en v1 tampoco representaría un formato publicado. La propuesta separa la evolución del archivo real y la adaptación de metadatos que entregue el propietario de políticas.

No se incorpora otra dependencia. Se reutilizan Drift 2.36.0, sqlite3 3.9.4 y crypto del lockfile integrado.

## Referencias consultadas

Se consultaron las secciones pertinentes de las referencias locales Almacenamiento, Migración/copia y mapa Mastery, y P02 §4.1. Los textos privados permanecen en su ubicación local. [Código integrado de A](https://github.com/MauricioART/quetzia/tree/4ca8e7f/packages/quetzia_storage) · [Aceptación](https://github.com/MauricioART/quetzia/issues/3#issuecomment-8154413600).
