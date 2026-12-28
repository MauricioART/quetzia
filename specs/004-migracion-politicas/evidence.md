# Evidencia local · QUETZIA-003-B

**Código probado** `193c0ec`, rama `feat/quetzia-003-b-politicas`, desde main `4ca8e7f`.
El solicitante aprobó el diseño `37190cb` en la sesión y autorizó implementar esta tarjeta. [Coordinación](https://github.com/MauricioART/quetzia/issues/3#issuecomment-8154810568).

## Entorno y resultados

Windows x64, Dart 3.14.4, Drift 2.36.0, sqlite3 3.9.4, motor SQLite 3.55.0 y test 1.32.0. El paquete del adaptador pasa a 0.2.0 y comparte esta versión con el historial de creación actual. La versión 1 existente conserva su app_version original.

| Comprobación | Resultado |
| --- | --- |
| Resolución offline con lockfile exigido | Código 0, dependencias y lockfile conservados |
| Formato del adaptador | 12 archivos Dart sin cambios |
| Análisis del adaptador | Sin incidencias |
| Pruebas de almacenamiento | 27 de 27, 11 de A, 6 de migración y 10 de políticas |
| Cobertura combinada del adaptador | 393 de 427 líneas ejecutables, 92,0 % |
| Paridad del núcleo | 16 casos en VM y los mismos 16 en Chrome, 32 ejecuciones aprobadas |
| Formato, análisis y árbol de paquetes previos | Código 0. El núcleo conserva solo quetzia_contracts como dependencia de producción |
| scripts/validate.py | 6 pruebas, configuración, hashes y flujo temporal Spec Kit aprobados |

El primer arranque de sqlite3 requirió descargar su biblioteca nativa fuera del entorno restringido. Chrome falló al iniciar dentro de ese entorno y pasó al repetir la prueba con acceso al navegador.

## TDD y trazabilidad

- **T001–T004 / US1 / SC-001/002/004.** Antes de implementar, la base de A permanecía en user_version 1 y la prueba esperaba 2. Tras implementar, una biblioteca v1 con envío, decisión, borrador, revocación y omisión migra con sus filas intactas. El historial agrega únicamente el paso 2. La copia contiene también datos confirmados en WAL y sigue abriendo como v1. Reabrir v2 no vuelve a copiar ni duplica historial. El catálogo nuevo coincide con el migrado.
- **T004 / FR-003.** Un fallo de reloj después de crear la copia revierte el paso de esquema, deja la biblioteca v1 intacta e informa una copia verificada para reintento. Una ruta de copia imposible conserva los datos. Se rechazan ámbito, checksum o catálogo incorrectos antes de copiar. El DDL histórico se trasladó sin cambios y su checksum se comprueba contra un literal obtenido del commit integrado de A.
- **T005–T008 / US2/US3 / SC-003/004.** Las pruebas de política fallaron inicialmente al faltar sus tipos y puertos. Después pasaron los selectores declarados 2.0 y 2.1, la conservación de identificadores v1 y desconocidos, el formato sin soporte y la configuración pendiente. Un registro sintético interno prueba la resolución 2.0 por revisión exacta, su persistencia y procedencia, manteniendo ausente el selector original.
- **T007–T008 / FR-006.** Contradicciones y cambios de contenido bajo la misma revisión revierten el lote completo. Se verifican permisos, biblioteca y cierre, JSON canónico, objetos inmutables y reintentos con las mismas filas y fecha. Se aceptan exactamente 1000 revisiones y 1 MiB UTF-8 por payload y se rechazan sus excesos, entradas vacías, objetos no JSON, ciclos y números no finitos.
- **T009 / FR-007/008.** La regresión de A mantiene sus comportamientos. Se actualizan únicamente sus expectativas de catálogo e historial para admitir el esquema 2. Los paquetes del núcleo y contratos permanecen sin cambios.

## Repetición

Desde packages/quetzia_storage, con Dart y la caché de dependencias preparados, ejecutar los comandos siguientes.

```text
dart --suppress-analytics pub get --offline --enforce-lockfile
dart --suppress-analytics format --output=none --set-exit-if-changed lib test
dart --suppress-analytics analyze --fatal-infos
dart --suppress-analytics test -r expanded --coverage=coverage/b-final
```

Se sumaron los contadores por archivo y línea de los informes JSON de esa ejecución para calcular la cobertura combinada. Para el núcleo se siguió la [guía de paridad](../002-nucleo-dart/paridad-dependencias/quickstart.md). Desde la raíz se ejecutó python scripts/validate.py.

## Revisión de integridad y alcance

La revisión con las guías Dart y seguridad comprobó SQL parametrizado, rollback del lote, congelación de entradas antes de la cola, control de ámbito antes de leer o escribir, FKs y restricciones, catálogo histórico, copia verificada y liberación de recursos. Se comparte la cola de A para las escrituras de borradores y políticas.

La API recibe un Map tipado con claves únicas. Su normalización valida valores JSON y conserva una copia canónica e inmutable. La validación editorial de parámetros y cualquier decodificador de importación curricular pertenecen al propietario que entrega esos metadatos. El registro real de correspondencias empieza vacío. Los identificadores desconocidos se conservan y bloquean la obtención de un selector utilizable.

## Verificación de B en GitHub Actions

El commit 937f201 aprobó las 27 pruebas de almacenamiento en Ubuntu 24.04 x64 y macOS 15 Intel x64. Ambos jobs usaron Dart 3.14.4 y SQLite 3.55.0 y aprobaron resolución con lockfile exigido, formato y análisis. Se verificaron la migración del archivo real de A, la copia v1, los casos de resolución de políticas y el bloqueo entre procesos. macOS esperó capacidad antes de iniciar y completó todas las pruebas.

[Linux](https://github.com/MauricioART/quetzia/actions/runs/52326156959/job/161833096458) · [macOS](https://github.com/MauricioART/quetzia/actions/runs/52326156959/job/161833096011) · [PR #64](https://github.com/MauricioART/quetzia/pull/64).

T010 y SC-005 tienen evidencia en los tres sistemas. La revisión de MauricioART se coordina en el issue #3 y el PR. La recuperación guiada y la matriz exhaustiva de interrupciones y versiones futuras corresponden a C. El issue #3 permanece abierto y B queda pendiente de revisión y aceptación.

La repetición del commit de evidencia encontró falta de capacidad de macOS Intel y GitHub canceló su asignación tras 15 minutos. El reintento tampoco recibió runner. Se cambia la matriz permanente al grupo oficial macos-15 arm64 para completar la verificación en otra capacidad. Los resultados aprobados de B en Intel permanecen enlazados arriba. El PR conserva el estado de los checks de la revisión más reciente.
