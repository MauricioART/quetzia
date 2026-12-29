# Plan técnico · QUETZIA-005-B · Aislamiento y reapertura sin red

**Estado** Aprobado para implementación en 3dcb7da · 2026-12-29 · `feat/quetzia-005-b-aislamiento` · [Base 61174db](https://github.com/MauricioART/quetzia/commit/61174dbd6b57ff2ef34401e13f33399ee4451413) · [Issue #5](https://github.com/MauricioART/quetzia/issues/5)

## Resumen

Una transición retira la sesión saliente, drena operaciones locales autorizadas y abre el par elegido con los controles de A. Cada apertura recibe una identidad irrepetible durante el proceso. Una posición de navegación por biblioteca permite ofrecer Continuar tras comprobar en el equipo el permiso y la revisión del bloque. La entrada local de A sigue disponible si la posición resulta inutilizable.

[Especificación](spec.md) · [Investigación](research.md) · [Modelo y migración](data-model.md) · [Contrato](contracts/sesion.md) · [Guía de pruebas](quickstart.md) · [Revisión de aislamiento](checklists/aislamiento.md)

## Contexto técnico

| Área | Decisión |
| --- | --- |
| Plataforma | Dart 3.14.4, Drift 2.36.0, sqlite3 3.9.4 y test 1.32.0. Reutilizar las dependencias fijadas de `quetzia_storage`. Validar Windows, macOS y Linux. |
| Persistencia | Registro de cuenta v1 de A y biblioteca v5 propuesta. Una fila opcional por biblioteca, copia previa, migración transaccional, recibos y bloqueo existentes. |
| Ciclo de vida | Un coordinador por cuenta en el isolate propietario. Una transición a la vez. Comparar identidad de apertura y permiso vigente en las fronteras de operación y entrega. |
| Alcance | El propietario de experiencia registra la última visita. Plataforma aporta almacenamiento, selección y control de sesión. El propietario del contenido resuelve permisos localmente. |
| Coste | Una lectura de posición por clave y verificación local por oferta. Medir tiempo de cierre, apertura y resolución con y sin posición. Contar conexiones, invocaciones a proveedores y consultas de contenido. |
| Límites | El repositorio aporta paquetes Dart. Se ensayará un propietario local sintético con permisos revocables. La aceptación del producto requiere la composición de escritorio, contenido distribuido y comprobación de interfaz. |

## Control constitucional antes y después del diseño

| Principio | Aplicación al plan y resultado de la revisión |
| --- | --- |
| I · Trazabilidad | #3 completado, A integrada por #68. FR-001 a FR-007 cubiertos en la matriz SC-001 a SC-005. Especificación y plan aprobados antes de la implementación. |
| II · Modularidad | El adaptador aplica el ciclo de vida con tipos existentes. El dominio permanece independiente de IO y Flutter. El contrato añade capacidad opcional a las aperturas actuales. |
| III · Integridad | La posición tiene propietario, revisión y recibo. Se preservan hechos, entregas e historial. Los ensayos usan tiempo fijo y fallos reproducibles. |
| IV · Privacidad | Comprobación antes de acceder, confirmar y publicar. La revocación retira vistas y la falta de autorización impide divulgar contenido. |
| V · Evidencia | Cada fase comienza con una prueba que reproduzca el riesgo. Distinguir resultados de almacenamiento, CI y validación del producto integrado. |

El diseño mantiene los ADR 0002 y 0003. La revisión del modelo y el contrato no identifica excepciones constitucionales.

## Estructura y orden de implementación

Rutas relativas a [quetzia_storage](../../packages/quetzia_storage/).

1. **US1 y US3.** En `test/profile_lifecycle_test.dart` y `test/dispatch_test.dart` reproducir la respuesta tardía, el acceso retenido y el cierre concurrente. En `lib/src/profile_coordinator.dart` extraer el uso de registro bajo una transición ya reservada. Añadir la identidad de apertura y la invalidación inmediata. Revisar `lib/quetzia_storage.dart`, `lib/src/policy_repository.dart` y `lib/src/dispatch.dart` para cubrir todos los accesos y el drenaje de #4.
2. **US2.** En `test/migration_test.dart` y `test/recovery_test.dart` fijar primero los controles de v4 y los cortes. Añadir `lib/src/schema_v5.dart`, adaptar `lib/src/migrations.dart`, las importaciones de versión, el lector y el historial. Mantener las comprobaciones de v1–v4 y mover las pruebas de versión futura al primer esquema posterior a v5.
3. **US2 y US3.** En `test/profile_navigation_test.dart` probar visitas, revocación y arranques sin red. Implementar `lib/src/navigation_repository.dart` con el escritor y los recibos existentes. Conectar el resolver local y la continuación al coordinador de A. Impedir que una respuesta antigua sobrescriba una visita posterior.
4. **Regresión.** Ejecutar la guía, revisar la matriz de sistemas y documentar la revisión y límites de la evidencia. Registrar por separado los ensayos pendientes de aplicación integrada de A y B antes de evaluar el cierre de #5.

## Complejidad y riesgos

La migración requiere una copia previa y eleva la versión mínima del lector. A cambio la posición comparte la protección y la recuperación de la biblioteca. La identidad de apertura añade estado efímero para distinguir dos sesiones del mismo par. El mayor riesgo es dejar un acceso directo sin comprobación. La matriz exige conservar deliberadamente referencias antiguas y usarlas después del cambio.
