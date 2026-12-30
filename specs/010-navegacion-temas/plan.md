# Plan técnico · QUETZIA-006-A · Navegación y temas 04

**Rama** `feat/quetzia-006-a-navegacion` · **Base** `origin/main` en `eccec0c` · **Fecha** 2026-12-29
[Especificación](spec.md) · [Investigación](research.md) · [Modelo](data-model.md) · [Contrato de interfaz](contracts/navegacion.md) · [Guía de validación](quickstart.md)

**Estado** Diseño aprobado para implementar A. La dependencia [#5](https://github.com/MauricioART/quetzia/issues/5#issuecomment-8200057346) sigue abierta. [Consulta en #6](https://github.com/MauricioART/quetzia/issues/6#issuecomment-8201044443) sobre la secuencia de integración. [Aprobación de A](https://github.com/MauricioART/quetzia/issues/6#issuecomment-8202255432) con preferencias por perfil durante la ejecución.

## Resumen

Prototipar en una ventana el camino desde Bienvenida hasta una explicación dentro de una lectura sin meta. El punto de prueba decisivo es volver al mismo bloque tras cambiar tema, escala y disposición, y recuperarlo en una nueva apertura solo si continúa autorizado. Usar perfiles y posiciones de #5 con material sintético local. La ficha de curso y la explicación son ejemplos navegables. El planificador, el lector de producto y los servicios de IA quedan fuera.

## Contexto técnico

- Flutter 3.50.4 y Dart 3.14.4 como base evaluada en [001](../001-viabilidad-entorno/research.md). Confirmar SDK y fijar el archivo de dependencias al crear la aplicación. Objetivos de C en Windows 11 x64, macOS 15 arm64 y Ubuntu 24.04 x64.
- En esta revisión existen [contratos](../../packages/quetzia_contracts/pubspec.yaml), [núcleo](../../packages/quetzia_core/pubspec.yaml) y [almacenamiento](../../packages/quetzia_storage/pubspec.yaml). La aplicación se añade en 006-A. Sin cambios de esquema, paquetes externos nuevos ni dependencias de escritorio en el núcleo.
- Mantener el estado de navegación en memoria y la posición confirmada en la biblioteca de #5. Usar una raíz temporal de pruebas, reloj controlado y catálogo local versionado. Para la demostración manual, usar una raíz exclusiva con sufijo `-Quetzia-006-A` para verificar reapertura sin tocar datos de producto. Sin despacho externo, telemetría, fuentes remotas ni almacén de credenciales.
- Probar con pruebas de estado, widgets, semántica e integración y una revisión humana. Registrar aparte el tiempo de apertura y la consulta local de Hoy. El objetivo de Pilar 10 de p95 ≤ 500 ms para Hoy excluye el arranque y no se acredita con datos simulados de A.

## Estructura de la aplicación

| Ubicación | Responsabilidad |
| --- | --- |
| `apps/quetzia_desktop/lib/main.dart` | Componer un coordinador por cuenta, permisos explícitos, catálogo, preferencias y ventana. |
| `lib/navigation/` dentro de la aplicación | Mantener apertura vigente, pila de rutas y retornos. Resolver acciones, caducidad y errores de los [contratos de 005-B](../009-aislamiento-perfiles/contracts/sesion.md). |
| `lib/presentation/` | Convertir estado en cabecera, menú, contenido, avisos y focos. Aplicar variante 04 y escala sin recrear la apertura. |
| `test/` e `integration_test/` | Probar transiciones y accesibilidad con señales controladas, incluidos cambios de permiso y dos perfiles homónimos. |

Los widgets reciben modelos de vista y eventos tipados. Solo la composición conoce directorios, catálogo y almacenamiento. El catálogo de ejemplo entrega disponibilidad, explicación, revisión y acceso por ámbito. La vista no calcula cobertura ni infiere permiso por existir una posición.

## Secuencia propuesta tras aprobación

1. **US1 · Acceso y lectura sin meta.** Escribir primero el caso de alta repetida y reapertura sin meta con el coordinador real. Reproducir la falta de oferta con la entrada predeterminada. Inyectar la resolución descrita en [investigación §2](research.md) y comprobar que solo la visita efectiva cambia posición.
2. **US2 · Navegación y retorno.** Probar primero el recorrido con teclado, dos niveles de detalle, pérdida del destino y cambio de ancho. Hacer que la ventana proyecte la misma pila en ambos diseños. Comprobar los estados de error y reintento.
3. **US3 · Temas y aislamiento.** Probar primero cambios de luminosidad, escala, perfil y revocación durante una carga. Aplicar los roles visuales y retirar todo el árbol de la apertura invalidada. Repetir QZ-10 con lector de pantalla.
4. **Revisión.** Adjuntar al PR futuro la matriz de [validación](quickstart.md) con resultados por revisión. Solicitar revisión del prototipo. Entregar a B la frontera de archivos y credenciales y a C los casos de foco y apertura. Mantener #5 y #6 abiertos hasta contar con su evidencia respectiva.

## Control constitucional antes y después del diseño

| Principio | Condición de entrada | Resultado del diseño |
| --- | --- | --- |
| I · Trazabilidad | #6, QZ-10, referencias y dependencias comprobadas | FR y SC trazados. Especificación y plan aprobados para A. La aceptación de #5 requiere validación integrada. |
| II · Modularidad | Respetar los puertos existentes | Composición en Desktop. Sin migración ni API nueva en el núcleo. |
| III · Integridad | Separar lectura, visita y progreso | Solo una visita autorizada usa la revisión de posición. Las consultas y ejemplos no crean evidencia pedagógica. |
| IV · Privacidad | Ámbito de una apertura y datos sintéticos | Permiso explícito, descarte de respuestas antiguas y cero solicitudes externas en la prueba. |
| V · Pruebas | Pruebas antes de código y evidencia por historia | Guía ejecutable por fases. Validación de producto y revisión humana pendientes. |

## Complejidad y decisiones

No se proponen excepciones a la constitución. Se autorizó iniciar A y mantener las preferencias solo durante la ejecución. Si se requiere persistencia entre procesos, revisar primero el contrato de preferencias y sus pruebas de recuperación. El [desglose de Spec Kit](tasks.md) cubre las tres historias y los siete requisitos.
