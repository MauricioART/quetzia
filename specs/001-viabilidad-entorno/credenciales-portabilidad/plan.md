# Plan de QUETZIA-001-B · Credenciales, portabilidad y recuperación

**Rama** `docs/quetzia-001-b-matriz` · **Especificación** [spec.md](spec.md)

## Resumen

Comparar los adaptadores acreditados en A, definir opciones de intercambio y recuperación, y dejar pruebas reproducibles para decidir por sistema. La matriz y los experimentos están en [research.md](research.md).

## Contexto técnico

- **Base candidata.** Flutter 3.50.4, Dart 3.14.4, `flutter_secure_storage` 11.2.0, `file_selector` 1.1.0, Drift 2.36.0 y SQLite 3.55.0 mediante `sqlite3` 3.9.4. Windows 11 x64, macOS 15 arm64 y Ubuntu 24.04 LTS x64.
- **Límite de plataforma.** El adaptador custodia secretos y protege archivos de revisión. El dominio entrega referencias, permisos y resultados tipados, sin dependencia de Flutter, IO ni Drift. La persistencia de producto y los contratos ejecutables se fijarán en sus paquetes correspondientes.
- **Artefactos.** Contenido curricular, copia de una biblioteca y sobre de revisión tienen propósitos y comprobaciones distintos. Datos sintéticos en los ensayos. La matriz fija casos y resultados esperados, sin fijar tamaños, perfiles de firma ni una versión de formato para producto.

## Control constitucional

| Principio | Comprobación |
|---|---|
| Trazabilidad | Vincular issue #1, tarjeta A y resultados por plataforma. El ADR está aprobado. La revisión final de referencias y evidencia se conserva como tarea explícita. |
| Modularidad | Mantener custodia e intercambio detrás del adaptador. Actividades conserva el estado de los encargos y decide la importación bajo sus permisos. |
| Integridad | Verificar instantánea consistente, IDs, referencias, versión, reanudación e idempotencia. Mantener la biblioteca anterior hasta confirmar que abre la nueva. |
| Seguridad y operación local | Usar bibliotecas mantenidas, validar entrada y destino, evitar secretos en artefactos y preservar el estudio local. |
| Evidencia | Distinguir prueba de A, ensayo de B, comprobación documental y prueba todavía pendiente. |

## Secuencia

1. Revisar la evidencia de A, las fuentes de plataforma y el flujo de recuperación. Registrar alternativas, límites y responsables en la matriz.
2. Aplicar la [decisión aprobada](../../../docs/adr/0002-credenciales-y-portabilidad.md), confirmar las referencias de diseño de B y delimitar el prototipo de interoperabilidad.
3. Ejecutar los casos en [quickstart.md](quickstart.md) con [tasks.md](tasks.md). Añadir esquemas y contratos ejecutables cuando se aprueben el formato y los paquetes de implementación.
