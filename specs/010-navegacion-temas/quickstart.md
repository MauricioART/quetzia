# Guía de validación · QUETZIA-006-A

[Especificación](spec.md) · [Contrato de navegación](contracts/navegacion.md) · [Modelo](data-model.md)

## Comprobación documental disponible ahora

Desde la raíz del worktree, con Python 3.12 y Git, comprobar que la funcionalidad activa es `specs/010-navegacion-temas`. Si no existe el selector local, fijar `SPECIFY_FEATURE_DIRECTORY` a ese valor solo durante la comprobación.

```powershell
python scripts/validate.py
python .specify/scripts/python/check_prerequisites.py --json --require-spec
git diff --check origin/main...HEAD
```

Esperar configuración y manifiestos válidos, seis casos de contexto aprobados, la ruta correcta con investigación, modelo, contratos y guía, y ningún error de espacios en el cambio confirmado.

## Preparación del prototipo

La implementación añade [la aplicación de escritorio](../../apps/quetzia_desktop/README.md) sobre `eccec0c`. Ejecutar desde la raíz de la rama de 006-A. Verificar Flutter 3.50.4 con Dart 3.14.4 y preparar las dependencias antes de desconectar la red.

```powershell
Set-Location apps/quetzia_desktop
flutter --version
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test integration_test
dart analyze --fatal-infos
flutter test --no-pub --coverage -r expanded
flutter devices
flutter test --no-pub integration_test/qz10_test.dart -d windows -r expanded
flutter run -d windows
```

Para la matriz de C sustituir `windows` por el destino de escritorio disponible en cada host. Usar una cuenta estándar y una raíz temporal vacía. Proveer dos perfiles homónimos A y B, un curso sintético con dos bloques por perfil, identificadores coincidentes, contenido distinguible y revisiones controlables. Preparar además un catálogo vacío y otro pendiente. Controlar permisos y demoras con señales explícitas. Contar consultas externas, incluidas las fallidas, accesos a credenciales, visitas y hechos pedagógicos. Bloquear red y dejar IA sin configurar.

## Matriz de aceptación propuesta

| Caso | Pasos y resultado esperado |
| --- | --- |
| Q1 · US1 · SC-001 | Crear A con teclado, editar idioma y zona, elegir biblioteca incluida y repetir la confirmación tras interrumpir la respuesta. Aparece un perfil. Consultar límites del curso, entrar y salir de Organizar mi estudio y pulsar Estudiar ahora. Se ve el primer bloque sin meta, diagnóstico ni plan. Cero llamadas externas o a credenciales. |
| Q2 · US2 · SC-002 | Desde el segundo bloque abrir Ver por qué y Detalle. Al 100 % y al 200 %, pasar de 900 a 899 unidades y volver. Cerrar por niveles con Escape y después repetir con el botón. Verificar ancla, criterio de búsqueda, selección y foco. Recorrer siete destinos con teclado y lector, incluido cambio de ancho con menú abierto y activador retirado. |
| Q3 · US2 · SC-003 | Probar primero el control sin resolución de entrada con contenido instalado. Confirmar que `chooseGoal` no ofrece reanudación. Con resolución local habilitada, guardar el segundo bloque, cerrar y reabrir dos veces sin meta. Continuar lleva al segundo bloque. Dos consultas de Hoy, la explicación y el cambio de tema dejan posición y progreso intactos. Revocar el bloque o cambiar su revisión antes del clic y durante la carga. Nunca presentar el contenido retirado. |
| Q4 · US3 · SC-004 | En cada perfil alternar Sistema, Claro y Oscuro y cambiar la luminosidad del equipo en cada modo. Medir texto, foco, controles y selección en ambas apariencias. Probar reducción de movimiento, escala 200 % y lectura en voz alta. Aplicar los mínimos de SC-004. Verificar que el foco de la tarjeta de sesión clara es blanco. |
| Q5 · US3 · SC-005 | Demorar una lectura, un aviso y un retorno de foco de A. Cambiar a B y volver a A antes de liberarlos. Buscar centinelas en pantalla, árbol semántico, anuncios y diagnósticos. Cero restos de la primera apertura. Revocar el perfil durante un diálogo y comprobar el selector filtrado. |
| Q6 · US1–3 · SC-003/005 | Ensayar biblioteca vacía, consulta pendiente, biblioteca ocupada, fallo de guardado y conflicto de posición. Distinguir incorporación, espera, reintento y refresco. Mantener la visita confirmada y una sola acción principal como máximo. Verificar foco y avisos, sin perder entrada autorizada. |

## Evidencia requerida

Por ejecución anotar fecha, commit, sistema y arquitectura, SDK, versión del catálogo, lector y versión, escala, ancho, tema, pasos, resultado observado, conteos y revisor. Registrar fallos y repeticiones con datos sintéticos. Adjuntar a #6 la revisión humana del prototipo. Diferenciar controles de widgets de observaciones con lector real.

Para cerrar el pendiente de [#5](https://github.com/MauricioART/quetzia/issues/5#issuecomment-8200057346), repetir con aplicación integrada y contenido distribuido según [005-A](../008-perfil-local/tasks.md) y [005-B](../009-aislamiento-perfiles/tasks.md). Registrar por separado los tres sistemas de C y el ensayo de credenciales A → B → A de B. Ninguna de esas ejecuciones se acredita con esta guía.
