# Decisiones de diseño · QUETZIA-006-A

Base inspeccionada el 2026-12-29 en [eccec0c](https://github.com/MauricioART/quetzia/commit/eccec0c875b14396d2135a58e6e7df834e3e8b5a). Referencias locales consultadas para la propuesta, pendientes de ratificación por el responsable. Guía de integración QZ-10, Pantallas «Ventana» y «Variante 04», Bosquejo §§1–2, Pilar 10 §§5–7, Interacciones §3.2, Diseño técnico y manual 04. Se conservan fuera del repositorio los originales y recursos gráficos.

## 1. Qué se puede revisar antes de cerrar #5

[001](https://github.com/MauricioART/quetzia/issues/1) acredita viabilidad y separa el aislamiento de credenciales entre perfiles para B. [002](https://github.com/MauricioART/quetzia/issues/2) acredita contratos y paridad del núcleo. [005](https://github.com/MauricioART/quetzia/issues/5#issuecomment-8200057346) reúne [alta](../008-perfil-local/evidence.md) y [aislamiento](../009-aislamiento-perfiles/evidence.md) en #68 y #69. Sus comprobaciones de almacenamiento dejan abierta la experiencia con la aplicación distribuida.

**Decisión propuesta.** Preparar la revisión de QZ-10 con un catálogo sintético, un directorio temporal y las operaciones reales de #5. Repetir después con contenido distribuido, sujeto al acuerdo del responsable. Un simulador de todo el ciclo ocultaría errores de autorización y reapertura. Dar por satisfecho #5 a partir de CI perdería la validación de producto.

## 2. Reanudar una lectura sin meta

El [coordinador](../../packages/quetzia_storage/lib/src/profile_coordinator.dart) fija la entrada al abrir. Sin `resolveEntry`, el contenido instalado conduce a `chooseGoal`. En [SessionNavigation](../../packages/quetzia_storage/lib/src/navigation_repository.dart) solo `home` permite ofrecer y abrir una posición. La prioridad de lectura vigente de Interacciones §3.2 se perdería al reabrir sin meta.

**Decisión propuesta.** El catálogo local de demostración inyecta `resolveEntry`. Para contenido verificado con lectura habilitada devuelve `home`, incluso sin meta. La entrada habilita la consulta de posición y no determina por sí sola la pantalla. La vista consulta después la oferta y el estado de meta. En la primera apertura sin oferta ni meta lleva al curso en Biblioteca. En Hoy sin oferta ni meta permite elegirla. Con oferta válida presenta Continuar antes de Elegir meta. Para biblioteca vacía confirmada usa `addContent`. Sin confirmación muestra espera o error recuperable.

Así se conserva el contrato de 005-B sin leer tablas, fabricar metas o relajar permisos. Fijar siempre `home` ocultaría bibliotecas vacías. Devolver siempre `chooseGoal` sin meta impediría la reanudación. La consulta real de contenido y metas queda a cargo de sus propietarios al integrar.

## 3. Estado de ventana y apariencia

**Decisión propuesta.** Una pila tipada por apertura y destinos estables permite convertir un panel en página al estrechar la ventana. Guardar referencias de retorno en vez de duplicar pantallas evita conservar widgets de un perfil retirado. Usar navegación, tema y semántica de Flutter sin incorporar un enrutador externo para siete destinos.

El [alta](../008-perfil-local/contracts/perfiles.md) admite nombre y fuente. Carece de campos de idioma, zona y apariencia. Proponer un repositorio en memoria por identificador de perfil dentro de la cuenta de demostración durante el proceso. Aplicar estos valores después de validar la apertura. Una preferencia global mezclaría perfiles. Persistirlos requiere decidir propietario, compatibilidad y recuperación antes de ampliar el alcance. El prototipo debe indicar esta duración.

## 4. Contraste de variante 04

El 2026-12-29 se calcularon en Python 3.12 los contrastes sRGB opacos de la paleta local. Para cada canal normalizado c, usar c/12,92 hasta 0,04045 y ((c+0,055)/1,055)^2,4 por encima. Ponderar por 0,2126, 0,7152 y 0,0722. Dividir la luminancia mayor más 0,05 por la menor más 0,05. Comparar antes del redondeo.

| Par de colores | Claro | Oscuro |
| --- | ---: | ---: |
| Texto principal sobre superficie | 15,61 | 14,13 |
| Texto secundario sobre superficie | 6,01 | 8,75 |
| Texto de acción sobre acción | 6,22 | 9,23 |
| Texto seleccionado sobre selección | 5,51 | 6,82 |
| Acento sobre tarjeta de sesión | 2,51 | 7,34 |
| Línea decorativa sobre superficie | 1,28 | 1,46 |

**Decisión propuesta.** En la tarjeta de sesión clara usar blanco como foco sobre el fondo azul de la tarjeta (15,61 a 1). En la oscura sirve el acento. Los separadores son decorativos. Ninguno delimita por sí solo un control. Verificar nuevamente los estados renderizados, incluidos botones enfocados, superposiciones y alto contraste. Estos cálculos no acreditan la accesibilidad de la aplicación.
