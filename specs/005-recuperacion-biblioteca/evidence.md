# Evidencia de QUETZIA-003-C · Windows, Linux y macOS

**Fecha** 2026-12-28 · **Rama local** `feat/quetzia-003-c-recuperacion` · **Base** `88e7ec5` · **Código probado** `7df46e6`

El solicitante aprobó especificación y plan de `8e9cc88` y autorizó implementar únicamente C. [Coordinación](https://github.com/MauricioART/quetzia/issues/3#issuecomment-8156613465) en el [issue #3](https://github.com/MauricioART/quetzia/issues/3), abierto. Se refrescó el contexto con `python scripts/sync_issues.py` y `python scripts/issue_context.py QUETZIA-003`. Se confirmó en GitHub la aceptación de [#2](https://github.com/MauricioART/quetzia/issues/2), la integración de [A](https://github.com/MauricioART/quetzia/pull/63) y [B](https://github.com/MauricioART/quetzia/pull/64) y la responsabilidad de la sesión C.

## Spec Kit

Los siete requisitos están cubiertos por [tareas](tasks.md) y cuatro criterios. El análisis previo no identificó contradicciones con el modelo, contrato o constitución. La lista de requisitos contiene 16 controles aprobados. Las ocho preguntas de [recuperación](checklists/recuperacion.md) se dejan al revisor. El solicitante ya indicó continuar. El paso de implementación no modifica esas marcas.

## Entorno y resultados

Windows x64, Dart 3.14.4, SQLite 3.55.0, sqlite3 3.9.4, Drift 2.36.0, test 1.32.0. Solo directorios temporales y registros sintéticos. El primer proceso hijo en el entorno restringido devolvió un error de Windows. Tras habilitar la ejecución de procesos en el host, el ensayo aislado y la suite completa pasaron.

| Comprobación | Resultado observado |
| --- | --- |
| Almacenamiento | 65 pruebas en 73 s, código 0. Se conservan 27 de A/B y se incorporan 38 de C. |
| Cobertura de líneas | 451 de 471, 95,8 %. Se sumaron los contadores por archivo y línea de los cuatro informes de esta ejecución para las fuentes de quetzia_storage. |
| Formato y análisis | 15 archivos del adaptador sin cambios de formato. Análisis sin incidencias en adaptador, contratos y núcleo. |
| Paridad de núcleo | 16 casos en cuatro archivos coinciden por nombre en VM y Chrome. 32 ejecuciones exitosas sin omisiones. La única dependencia de producción del núcleo sigue siendo quetzia_contracts. |
| Gobernanza | Seis pruebas, verificación de configuración y hashes y recorrido temporal de Spec Kit aprobados. |
| Compatibilidad | Scripts de esquema, contratos del núcleo, manifiestos y lockfiles sin cambios. |

## Pruebas primero y comprobación posterior

| Historia | Fallo comprobado antes del cambio | Resultado final |
| --- | --- | --- |
| US2 · FR-001/004 · SC-002 | La apertura de v3 solo devolvía configuration. | 16 casos. Dos rechazos antes del escritor para versiones 0, negativa, 3 y máxima positiva, archivos vacíos o ilegibles y cuatro incoherencias en cada versión válida. El cambio futuro confirmado solo en WAL conservó los bytes del principal y del WAL, versión y dato testigo. Una política desconocida se puede consultar y su evaluación permanece bloqueada. |
| US1 · FR-002/003/004 · SC-001 | Al pedir interrupción tras ejecutar el script se recibió una apertura exitosa porque faltaba ese punto de corte. | Diez casos. Se inyectaron tanto excepciones como salidas abruptas en los cuatro puntos. Una copia dañada y una copia de otro ámbito impidieron migrar. |
| US3 · FR-005/006/007 · SC-003/004 | El error ante original ausente carecía de acción. | Doce casos. Se verificaron contención local y entre procesos, espera agotada, permisos de lectura, ámbito, revalidación, referencias de intentos consecutivos, fallo de lector, resultado incierto y diagnósticos acotados. |

### Cortes y reapertura

En cada fila se ejecutó una excepción con limpieza y, por separado, la salida inmediata de otro proceso. El ensayo de salida parte de una escritura confirmada en WAL sin cerrar la conexión. Se comprobó el catálogo, historial, integridad, claves y contenido antes del reintento y en dos aperturas. Se preservó una copia parcial sintética sin seleccionarla.

| Momento de salida | Código del hijo | Estado al inspeccionar | Resultado de la reapertura |
| --- | --- | --- | --- |
| C1 · Destino reservado | 71 | v1, sin copia verificada del intento | Nueva copia válida y una migración |
| C2 · Copia verificada | 72 | v1 y copia v1 | Se preservó la copia y se migró con otra |
| C3 · Script aplicado sin confirmar | 73 | v1, sin tablas v2, copia v1 | La migración posterior produjo v2 íntegra |
| C4 · Confirmación anterior al lector | 74 | v2 y copia v1 | Se abrió v2 directamente sin otra copia |

En las 16 aperturas se recuperaron el envío, la decisión, la versión y contenido del borrador, el consentimiento revocado y una omisión tras descartar la caché. El historial quedó con una entrada por versión. La primera apertura tardó entre 25 y 99 ms y la segunda entre 24 y 37 ms, redondeando los límites hacia fuera. Son mediciones sobre datos mínimos, sin objetivo de rendimiento para bibliotecas reales.

## Reproducción

En packages/quetzia_storage, con el binario nativo y dependencias disponibles, se ejecutó lo siguiente.

```text
dart --suppress-analytics pub get --offline --enforce-lockfile
dart --suppress-analytics format --output=none --set-exit-if-changed lib test
dart --suppress-analytics analyze --fatal-infos
dart --suppress-analytics test -r expanded --chain-stack-traces --coverage=coverage/c-final
```

En la raíz se ejecutó `python scripts/validate.py`. Se siguió la [paridad de núcleo](../002-nucleo-dart/paridad-dependencias/quickstart.md) con resolución offline, comprobación de lockfile del núcleo y comparación de informes JSON. La [guía de C](quickstart.md) describe la preparación.

## Límites

Las salidas de proceso no simulan un corte eléctrico ni una avería de disco. El caso C1 ocurre antes de la copia y se complementa con archivos parciales y verificación fallida. Se simulan la pérdida de confirmación y la necesidad de permisos de escritura en la inspección. No se forzó un fallo físico de la propia instrucción de reversión. No se restauran automáticamente copias. La revisión humana sigue pendiente.

## T010 · GitHub Actions

En el [PR #65](https://github.com/MauricioART/quetzia/pull/65), revisión 1b52797 del 28 de diciembre de 2026, pasaron las 65 pruebas en [Ubuntu 24.04 x64](https://github.com/MauricioART/quetzia/actions/runs/52375929079/job/162003813202) y las mismas 65 en [macOS 15 arm64](https://github.com/MauricioART/quetzia/actions/runs/52375929079/job/162003813695). Ambos ejecutaron Dart 3.14.4 y SQLite 3.55.0. Pasaron la resolución con lockfile, formato, análisis y la suite de almacenamiento con bloqueo entre procesos y recuperación. Governance y CodeQL también pasaron.
