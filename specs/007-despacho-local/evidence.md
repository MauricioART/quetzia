# Evidencia de QUETZIA-004-B · Despacho local recuperable

**Fecha local** 2026-12-28 · **Base** `fd25187` · **Diseño aprobado** `cfd2062` · **Implementación** `06bcc0c`

El solicitante aprobó la [especificación](spec.md) y el [plan](plan.md) antes de implementar. La sesión B quedó [registrada en el paquete #4](https://github.com/MauricioART/quetzia/issues/4#issuecomment-8168470543). La dependencia [#3](https://github.com/MauricioART/quetzia/issues/3) está aceptada y [A](../006-comandos-cola-local/evidence.md) se integró en [#66](https://github.com/MauricioART/quetzia/pull/66).

## Alcance y entorno

Las pruebas emplean archivos temporales en disco, un reloj fijo y propietarios sintéticos. El recorrido usa el lector, el escritor y la apertura de producción. El efecto local observable es la inserción de un evento derivado. El caso entre propietarios usa el comando de borrador y su recibo durable. Los puertos actuales de borradores y políticas siguen generando cero eventos de negocio. La sesión no añade reglas pedagógicas ni suscripciones de producto.

Windows x64, Dart 3.14.4, SQLite 3.55.0, sqlite3 3.9.4, Drift 2.36.0 y test 1.32.0. El adaptador pasa a 0.4.0. No se modificaron los scripts v1 a v3 ni los archivos de bloqueo. La [guía](quickstart.md) contiene los comandos reproducibles.

| Verificación | Resultado |
| --- | --- |
| `dart pub get --offline --enforce-lockfile` | Resolución local correcta. |
| `dart format --output=none --set-exit-if-changed lib test` y `dart analyze --fatal-infos` | 26 archivos sin cambios de formato y análisis sin incidencias. |
| `dart test -r expanded --chain-stack-traces` | 125 de 125 en 126 s en la ejecución final de Windows. |
| `python scripts/validate.py` | Seis pruebas aprobadas, hashes y recorrido temporal de Spec Kit correctos. |
| `git diff --cached --check` | Sin errores. |

## Comprobaciones por criterio

| Cobertura | Prueba y resultado |
| --- | --- |
| FR-001/002 · SC-001 | Dos solicitudes concurrentes y dos reaperturas dejan una marca y un evento derivado por consumidor. Repetir el comando mantiene el resultado y cambiar la carga produce conflicto. Las salidas del proceso tras el efecto, tras la marca y tras confirmar dejan respectivamente cero, cero y un efecto antes de reanudar. Todos terminan con uno. Un rechazo revierte el trabajo parcial. |
| FR-003 · SC-002 | El destino confirma y pierde la respuesta. Una petición distinta con la misma identidad produce conflicto. La carga original recupera el recibo y completa la entrega. Se observa una única actualización en destino. Una respuesta tardía no alcanza la nueva apertura. |
| FR-004/005 · SC-003 | Con página de uno, Y1 avanza y X2 espera por X1 durante dos aperturas. Se descartan revisiones de otra entidad, familia o consumidor. Llegada X1, los efectos de X se observan en orden X1, X2. Se comprobó recuperación mediante comando del propietario, espera sin predecesora y ciclo sin progreso. |
| FR-005/006 · SC-004 | Un formato futuro con referencias incompatibles se aísla antes de decodificar. Un aviso válido avanza. Un lector compatible reanuda la entrega. La revocación impide consultar el estado, iniciar la llamada o confirmar el efecto según el momento de la retirada. Solo se guardan motivos acotados. |
| FR-007 · SC-005 | Se validaron orígenes v1, v2 y v3, respaldo verificado, integridad, doble apertura y rechazo de v5 solo en WAL. Una cola v3 con huecos conserva recibos y posiciones tras los cortes de migración. La siguiente posición es 5 y la tabla de entregas empieza vacía. |

## Incidencias y mediciones

La prueba inicial de actualización encontró v3 en lugar de v4. Antes de implementar faltaban el despacho y el acceso a diagnósticos. Las tres pruebas causales fallaron sin las esperas. La lectura de una versión desconocida intentaba interpretar sus referencias. La revisión de coherencia identificó dos regresiones adicionales reproducidas y corregidas. Un fallo del aviso posterior a la confirmación ocultaba el éxito y una revocación en la salida del escritor permitía una llamada indebida.

En el entorno restringido de Windows, diez pruebas de procesos hijos terminaron con código -1073741816. Las 61 de migración y recuperación pasaron con el SDK de Windows fuera de ese entorno. La primera ejecución completa dio 123 de 124. Se corrigió la expectativa del catálogo de 12 a 13 tablas, se comprobaron el índice y la clave externa y se añadió la prueba de retiro de la conexión tras confirmación incierta.

En la ejecución final, 12 revisiones en orden inverso necesitaron 12 pasadas en 210 ms incluida la apertura. Un historial de 212 entregas completadas se recorrió en una pasada de 55 ms. SQLite usó `events_by_revision`. Son mediciones puntuales. El barrido crece con el historial y las cadenas inversas largas pueden exigir una pasada por revisión.

## Revisión pendiente

Faltan la matriz Storage de Ubuntu 24.04 y macOS 15 y la revisión independiente de B. El paquete #4 sigue abierto. Las ejecuciones de VM y Chrome de A corresponden al núcleo sin cambios y no se cuentan como pruebas nuevas de B.
