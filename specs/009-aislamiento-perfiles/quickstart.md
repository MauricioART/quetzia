# Guía de validación · QUETZIA-005-B

[Especificación](spec.md) · [Contrato](contracts/sesion.md) · [Migración](data-model.md)

## Revisión del diseño

Desde la raíz del directorio de trabajo con Python 3.11 o posterior.

```powershell
python scripts/validate.py
python .specify/scripts/python/check_prerequisites.py --json --require-spec
git diff --check
```

## Ensayos de aceptación

Usar una raíz temporal privada, reloj fijo y dos perfiles homónimos A y B. Preparar bloques con el mismo identificador en ambas bibliotecas y centinelas distintos para vistas, borradores y eventos. Usar un propietario local de prueba con revisión y autorización modificables. Controlar las esperas con señales explícitas. Contar accesos a contenido, red, IA, credenciales y publicaciones por identidad de apertura.

| Verificación | Acción y resultado esperado |
| --- | --- |
| SC-001 · US1 · FR-001/002 | Calentar la caché de A. Retener referencias a sesión, almacén y políticas. Suspender una lectura, cambiar a B, volver a A y liberar la lectura. Las referencias anteriores se rechazan y solo se muestran vistas de la apertura nueva. Repetir con permiso revocado durante la espera y con caché caliente. |
| SC-002 · US1 · FR-001/003/007 | Competir con dos cambios, cerrar durante la resolución de entrada y ocupar B desde otro proceso. Una sola transición aceptada, sin preferencia parcial. Reintentar al liberar. Comprobar el mismo par, un par cruzado y una operación de origen antiguo. |
| SC-002 · US1 · FR-003 | Demorar por separado una escritura, `send` y `recover`. Cambiar a B y liberar cada espera. La escritura aceptada se confirma solo en A si sigue autorizada. Revocar antes del turno del escritor debe impedirla. Las respuestas externas tardías dejan B intacta. Volver a A y verificar reintento idempotente. |
| SC-003 · US2 · FR-004/006 | Abrir y guardar A1, A2 y B1. Reiniciar dos veces por perfil sin red ni proveedor. Ofrecer A2 y B1 respectivamente. Cero llamadas a red, IA o credenciales. Contar hechos antes y después de consultar Inicio. Probar además biblioteca vacía, contenido sin meta y ausencia de posición. |
| SC-004 · US3 · FR-002/005/007 | Retirar acceso al perfil o solo al bloque antes de la consulta, durante la resolución y entre oferta y apertura. Variar revisión, pertenencia, ausencia y permiso desconocido. Selector si falla el perfil, entrada local si falla el bloque. Cero contenido no autorizado y cero centinelas en diagnósticos. |
| SC-005 · US2 · FR-003/004/006 | Terminar un proceso antes y después de confirmar la posición. Reabrir dos veces y repetir la misma petición. Probar conflicto de carga y revisión antigua. Inyectar disco lleno. Preservar la última posición confirmada, los borradores y los recibos. |
| SC-005 · Migración | Probar creación y orígenes v1–v4. Interrumpir al aplicar v5 y tras confirmar antes de abrir el lector. Comparar filas e historial previos, copia verificada y ausencia inicial de posición. Abrir v5 dos veces. Rechazar v6 antes del escritor. |

En `packages/quetzia_storage` con Dart 3.14.4, dependencias fijadas y SQLite disponible. La ejecución de cortes requiere procesos hijos.

```powershell
dart pub get --offline --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test
dart analyze --fatal-infos
dart test test/profile_lifecycle_test.dart test/profile_navigation_test.dart test/dispatch_test.dart -j 1 -r expanded
dart test -j 2 -r expanded --chain-stack-traces
```

Recoger revisión, sistema, SDK, versión inicial y final, conteos y tiempos por fase. En Windows, Ubuntu y macOS comprobar también con la aplicación integrada, cuenta estándar y contenido distribuido. Observar el cambio sin restos de la vista anterior, navegación por teclado, foco y anuncios del lector de pantalla. Medir solicitudes externas con conectividad bloqueada, incluidas las fallidas. Mantener trazables T013 y T014 de [A](../008-perfil-local/tasks.md).
