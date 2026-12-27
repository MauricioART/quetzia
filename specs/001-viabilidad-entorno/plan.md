# Plan de QUETZIA-001-A · Viabilidad del entorno

**Rama** `feat/nexo-001-a-viabilidad`
**Fecha** 2026-12-27
**Especificación** [Requisitos y pruebas](spec.md)

## Resumen

Inventariar el entorno disponible, comprobar las versiones candidatas y preparar una prueba repetible de compilación y apertura por plataforma. Registrar la evidencia de acceso y las decisiones pendientes de conectores y capacidad. Responsable en GitHub: MauricioART.

## Contexto técnico

- Flutter 3.50.4 estable y Dart 3.14.4 como pareja candidata. Windows 11 x64, macOS 15 arm64 y Ubuntu 24.04 x64 son los destinos de trabajo. Las versiones, fuentes y limitaciones están en [investigación](research.md).
- Los adaptadores candidatos cubren SQLite/Drift, carpetas, archivos, apertura de URL y almacén seguro. La prueba de entorno comienza con un proyecto temporal generado por Flutter y después comprueba los plugins en cada host.
- No hay manifiesto Dart/Flutter en la revisión base. La prueba de compilación usa un proyecto descartable y datos sintéticos. Se identifican por separado la compilación, la apertura y las operaciones de plugins.

## Comprobación constitucional

| Principio | Comprobación |
|---|---|
| I. Trazabilidad | El issue fija alcance y aceptación. FR-001 a FR-003 se verifican en las tareas de la tarjeta A. La fuente de diseño autorizada queda pendiente de confirmación antes de fijar dependencias. |
| II y III. Modularidad y reproducibilidad | Las dependencias candidatas se evalúan en escritorio. El estándar de núcleo independiente y la paridad VM/Chrome corresponden a QUETZIA-002. Se registran revisión, versiones y entorno de cada prueba. |
| IV. Privacidad y operación local | Usar datos sintéticos. Verificar la suscripción mediante el flujo oficial y una cuenta de prueba autorizada antes de declarar soporte. Mantener el estudio local disponible sin ese conector. |
| V. Evidencia | Comprobar compilación y apertura en cada plataforma y registrar los bloqueos sin inferir resultados. Obtener aprobación del responsable antes de fijar la configuración o implementar conectores. |

## Estructura y secuencia

1. [Investigación](research.md) · Inventario inicial y revisión de fuentes.
2. [Guía de prueba](quickstart.md) · Pasos y resultados esperados para reproducir el entorno.
3. [Tareas](tasks.md) · Ejecuciones por host, revisión de elegibilidad y aceptación.

Los entregables están en `specs/001-viabilidad-entorno/`. El inventario no introduce contratos ni un modelo de datos de producto.
