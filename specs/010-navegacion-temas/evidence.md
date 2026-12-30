# Evidencia local · QUETZIA-006-A

2026-12-29 · Windows 11 x64, compilación 26300 · Flutter 3.50.4 estable (`fd84ba6db8`) · Dart 3.14.4 · Drift 2.36.0 · sqlite3 3.9.4.

[Plan](plan.md) · [Tareas](tasks.md) · [Guía Q1–Q6](quickstart.md) · [Aprobación y alcance](https://github.com/MauricioART/quetzia/issues/6#issuecomment-8202255432)

## Revisión y método

Base `eccec0c`, diseño `03b4305`, rama `feat/quetzia-006-a-navegacion`. La comprobación previa de Spec Kit encontró los siete requisitos cubiertos por las tres historias y una lista de calidad completa (16/16). La aprobación permite implementar el prototipo mientras [#5](https://github.com/MauricioART/quetzia/issues/5#issuecomment-8200057346) sigue pendiente de validación integrada.

- **Fallo inicial · `a7fca2e`.** Flutter encontró cero acciones Crear perfil. Con una fuente instalada de ejemplo y una visita confirmada, la entrada predeterminada de #5 devolvió una oferta nula tras reabrir sin meta.
- **Implementación · `6c0c23f`.** La [composición de escritorio](../../apps/quetzia_desktop/lib/navigation/catalog.dart) permite consultar posiciones cuando reconoce el curso instalado. Se verificó con 13 pruebas y el recorrido de integración. La prueba de regresión de reanudación ahora atraviesa la sesión de la aplicación y dos reaperturas.
- **Revisión · `0f66e96`.** Se separaron Bienvenida y componentes compartidos, se vinculó el retorno a la apertura original y se añadió la prueba de nueva instancia. Pasaron 14 pruebas y la integración de Windows. Tras la ejecución se añadieron llaves a una condición para el análisis estático, sin cambiar su comportamiento.

## Resultados por recorrido

| Caso | Pruebas y observación |
| --- | --- |
| Q1 · US1 | [Sesión](../../apps/quetzia_desktop/test/session_test.dart) recuperó un alta con carga fallida y evitó la duplicación por segundo envío. [Ventana](../../apps/quetzia_desktop/test/window_test.dart) mostró el error de nombre y conservó los campos. El recorrido de escritorio llegó desde Bienvenida al curso y la lectura sin crear meta. |
| Q2 · US2 | Se preservaron filtro y foco al volver. Con texto al 200 % se probaron anchos 899, 900 y 400 y los siete destinos. La integración detectó un salto incorrecto desde el título hacia el menú lateral. Con orden de lectura separado para el contenido, Tab llegó a Ver por qué, Intro lo abrió y dos pulsaciones de Escape devolvieron el foco a Detalle y Ver por qué. |
| Q3 · US2 | La posición estaba vacía antes de confirmar la visita. Se recuperó el segundo bloque después de dos reaperturas. Retirar el permiso impidió presentar la lectura sin cerrar la biblioteca. |
| Q4 · US3 | En el selector de apariencia se corrigió la superficie que tapaba la respuesta visual. Sistema reaccionó al brillo del equipo y los modos fijos conservaron su valor. Se midieron seis pares de color en ambas paletas. Una instancia nueva recuperó la posición y volvió a Sistema. |
| Q5 · US3 | Con dos perfiles homónimos se descartó una carga demorada tras A → B → A. Se retiró la lectura al perder permiso. El filtro privado del perfil anterior desapareció de la pantalla y de la semántica de Flutter. |
| Q6 · US1/2 | Se probaron una biblioteca vacía, otra ocupada y su reapertura después de liberarla, cancelación de una petición pendiente y conflicto entre posiciones. La visita concurrente confirmada se mantuvo. |

## Comandos y alcance

Ejecutados desde [la aplicación](../../apps/quetzia_desktop/README.md) con caché local de dependencias. La DLL de SQLite se reutilizó tras cotejar su huella con la de la dependencia fijada. Los ensayos usaron directorios temporales con SQLite real y datos sintéticos.

| Comprobación | Resultado |
| --- | --- |
| `flutter --no-version-check pub get --offline` | Dependencias resueltas y archivo de bloqueo generado. |
| `dart format --output=none --set-exit-if-changed lib test integration_test` | 10 archivos, cero cambios. |
| `dart analyze --fatal-infos` | Sin hallazgos. |
| `flutter --no-version-check test --no-pub --coverage -r expanded` | 14/14. Cobertura agregada de líneas en lib de 574/700 (82 %), sin sumar integración. |
| `flutter --no-version-check test --no-pub integration_test/qz10_test.dart -d windows -r expanded` | [1/1 en Windows Debug](../../apps/quetzia_desktop/integration_test/qz10_test.dart). Interacción mixta de puntero y teclado con escala inyectada al 200 %, modo oscuro y continuación al reabrir. |
| `flutter --no-version-check build windows --release --no-pub` | Compilación x64 correcta en 89 s. Ejecutable, DLL y recursos locales en `build/windows/x64/runner/Release/`. La automatización se ejecutó en Debug. |
| Desde la raíz, `python scripts/validate.py`, `check_prerequisites.py --json --require-tasks --include-tasks` y `git diff --check origin/main...HEAD` | Configuración válida, seis pruebas aprobadas, artefactos encontrados y diff sin errores. |

## Qué queda por verificar

T015 requiere revisión humana del prototipo con lector de pantalla real, recorrido completo solo con teclado y contraste renderizado. Se usó una marca provisional de texto e icono de Material para evitar incorporar recursos gráficos privados. Queda validar la identidad final. No se ensayó disco lleno desde la ventana ni se midieron peticiones a nivel del sistema. El prototipo se compone sin proveedor de IA ni almacén de credenciales.

Las pruebas con el curso de ejemplo no acreditan la distribución de contenido ni la aceptación de #5. Archivos, aislamiento de credenciales y modo en memoria siguen en B. La matriz de tres escritorios sigue en C. No se ejecutaron macOS ni Ubuntu.

## Revisión de accesibilidad del PR #70

En Windows Debug con perfil temporal, Narrador anunció «Título de página, Hoy» y «Título de página, Lectura». Flutter exponía los encabezados como grupos en Windows. La nueva etiqueta identifica el título como texto y no garantiza navegación por encabezados nativos.

Ordenar los nodos por sí solo dejó un salto en lectura continua. En Lectura, Tab ahora enfoca el párrafo en Windows. Desde Continuar, Intro y dos Tab permitieron escuchar el título, el párrafo completo de «Nacen las nubes» y «Ver por qué», en ese orden. Intro, Tab e Intro abrieron Explicación y En detalle. Dos Escape devolvieron el foco a Detalle y Ver por qué. La validación de voz cubre el recorrido por foco. La lectura continua con Insert+R queda pendiente.

Pasaron las 14 pruebas locales, el análisis estático y `flutter test -d windows integration_test/keyboard_review_test.dart` con escala de texto al 200 % en el segundo bloque. Se mantiene T015 para revisión humana.
