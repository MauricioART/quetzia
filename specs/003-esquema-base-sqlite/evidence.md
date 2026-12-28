# Evidencia local · QUETZIA-003-A

**Revisión probada** `735b4d1` en `feat/quetzia-003-a-esquema-base`, desde `main` en `56b6b66`. El solicitante aprobó el diseño de `ff540a7`, las referencias locales de Almacenamiento y QZ-12 y las dependencias en la sesión de trabajo. [Coordinación](https://github.com/MauricioART/quetzia/issues/3#issuecomment-8143186694) · [Dependencia completada](https://github.com/MauricioART/quetzia/issues/2)

Windows x64, Dart 3.14.4, Drift 2.36.0, sqlite3 3.9.4, motor SQLite 3.55.0 y test 1.32.0. Se utilizaron archivos temporales locales, referencias sintéticas y un reloj fijo.

## Pruebas del adaptador

Ejecutar en `packages/quetzia_storage` con la caché de paquetes disponible. El primer arranque de sqlite3 descargó la biblioteca nativa de Windows.

```text
dart --suppress-analytics pub get --offline
dart --suppress-analytics format --output=none --set-exit-if-changed lib test
dart --suppress-analytics analyze --fatal-infos
dart --suppress-analytics test -r expanded --coverage=coverage
dart --suppress-analytics pub deps --no-dev
```

Se verificaron cuatro archivos Dart sin cambios de formato y el análisis terminó sin incidencias. Pasaron los 11 casos. El informe de cobertura de quetzia_storage.dart registró 167 de 185 líneas ejecutables (90,3 %).

| Historia | Fallo inicial y verificación final |
| --- | --- |
| US1 · T002–T004 | El catálogo vacío devolvió cero tablas de ocho. Tras implementar el esquema, se verificaron el catálogo, WAL, integridad, restricciones, claves externas, índice parcial y reapertura. Se rechazaron ámbitos incompatibles. Dos bibliotecas con los mismos identificadores devolvieron decisiones distintas. Un fallo de creación dejaba un archivo que impedía reintentar. La prueba de regresión pasó tras reservar el archivo de forma exclusiva y limpiar la creación fallida. |
| US2 · T005–T006 | El primer conjunto de pruebas del adaptador falló al cargar los puertos aún ausentes. Con el adaptador, Drift rechazó la configuración prematura de la conexión. Tras configurarla después de abrirla, QZ-12 conservó envío, decisión, referencia y versión del borrador, revocación y omisión. Se probaron permisos, intentos enviados, entradas inválidas y el aislamiento de la caché. |
| US3 · T007–T008 | Tras resolver la apertura común, dos actualizaciones de una revisión produjeron un éxito y un conflicto. Una escritura externa sin confirmar permitió ver el estado anterior. La espera agotada devolvió un error recuperable y el reintento pasó. El cierre terminó las escrituras aceptadas. Un proceso separado comprobó la exclusión, leyó el estado tras reabrir y terminó sin cerrar la conexión. El proceso original pudo recuperar la biblioteca. |

## Regresión y alcance

T001 y T009 siguieron la [guía de paridad](../002-nucleo-dart/paridad-dependencias/quickstart.md) con resolución offline y lockfile exigido en el núcleo. Los dos paquetes previos pasaron formato y análisis. El árbol de producción del núcleo sigue limitado a quetzia_contracts. El primer inicio de Chrome falló dentro del entorno restringido. Al repetir `dart --suppress-analytics test -p vm -p chrome -r expanded` con acceso a Chrome pasaron 32 ejecuciones, 16 por plataforma. En la raíz, `python scripts/validate.py` pasó las seis pruebas, la configuración y el flujo temporal de Spec Kit.

El adaptador se verificó en Windows y en los runners de Linux y macOS indicados a continuación. El proceso de escritorio debe centralizar las aperturas en un mismo isolate. La cola usa operaciones SQLite síncronas en ese isolate. El propietario entrega el ámbito autorizado y conserva el contenido privado referenciado. Los hechos confirmados se preparan en las pruebas. El alcance de A termina en la lectura actual y la escritura versionada de borradores. B y C siguen pendientes en el [issue #3](https://github.com/MauricioART/quetzia/issues/3).

## Verificación en GitHub Actions

Sobre el commit 49e5e9f, las 11 pruebas de almacenamiento pasaron tanto en Ubuntu 24.04 x64 como en macOS 15 arm64. Ambos runners usaron Dart 3.14.4 y SQLite 3.55.0 y aprobaron resolución con lockfile, formato y análisis. La prueba US3 abrió otro proceso, verificó el rechazo por bloqueo, reabrió la biblioteca y terminó sin cierre normal. El proceso inicial recuperó después la biblioteca con los registros esperados.

[Linux](https://github.com/MauricioART/quetzia/actions/runs/52254978203/job/161594825200) · [macOS](https://github.com/MauricioART/quetzia/actions/runs/52254978203/job/161594825642) · [PR #63](https://github.com/MauricioART/quetzia/pull/63)

La solicitud de revisión a MauricioART se registró en el issue #3. El autor del PR es también MauricioART, por lo que la revisión se coordina mediante comentarios. El issue continúa abierto para las tarjetas pendientes.

El último commit de evidencia encontró un fallo de aprovisionamiento del runner macOS arm64 antes de ejecutar pasos. Un reintento volvió a quedar en cola. Se cambia la matriz permanente a macos-15-intel, imagen x64 oficial, para verificar el mismo bloqueo de archivos en un grupo de capacidad distinto. Se conserva la evidencia anterior de macOS arm64.
