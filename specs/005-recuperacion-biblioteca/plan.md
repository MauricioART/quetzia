# Plan técnico · QUETZIA-003-C

**Rama** `feat/quetzia-003-c-recuperacion` · **Base** `origin/main` en `88e7ec5` · **Fecha** 2026-12-28 · [Especificación](spec.md) · [Issue #3](https://github.com/MauricioART/quetzia/issues/3)

**Estado** Diseño para aprobación humana. Implementación pendiente.

## Resumen

Al volver a abrir una biblioteca, comprobar primero qué quedó confirmado. Si sigue en la versión anterior íntegra, hacer otra copia verificada y volver a migrar. Si ya está actualizada, abrir sin repetir la migración. Ante una versión posterior, indicar que hace falta una aplicación compatible. Ante un estado incierto, conservar los archivos para revisión.

## Contexto técnico

| Aspecto | Decisión |
| --- | --- |
| Producto y escala | Adaptador local de escritorio, una biblioteca por apertura, un escritor por biblioteca, versiones 1 y 2. |
| Herramientas | Dart 3.14.4, Drift 2.36.0, sqlite3 3.9.4, test 1.32.0. Mismo lockfile y dependencias de B. |
| Persistencia | SQLite nativo, WAL, synchronous FULL, claves foráneas, historial y scripts congelados. Sin v3 ni otra tabla. |
| Coste | Una comprobación previa en lectura para bibliotecas existentes. Verificar íntegramente origen y copia antes de migrar. Sin sondeo ni reintentos en bucle. Mantener espera configurada de A y medir la apertura en las pruebas para detectar regresiones. |
| Plataformas | Windows x64 local y matriz Storage en Ubuntu 24.04 y macOS 15 al publicar la implementación. |
| Condiciones | Operación local con ámbito autorizado, datos sintéticos, sin proveedor externo, sin cambiar contratos de núcleo, solicitudes ni selectores. |

## Control constitucional

| Principio | Antes de investigar | Tras diseñar |
| --- | --- | --- |
| I · Trazabilidad | #2 aceptado, A y B en main, C pendiente. | FR-001 a FR-007 enlazados con SC-001 a SC-004 y la matriz de pruebas. |
| II · Modularidad | El adaptador es responsable del ciclo de apertura. | Firma de apertura y códigos del núcleo conservados. El contrato amplía los diagnósticos locales. |
| III · Integridad | QZ-12 y Almacenamiento autorizados. | Copia comprobada, transacción única, sin inferir revisiones, reactivar permisos ni repetir envíos. |
| IV · Privacidad | Perfil y biblioteca autorizados por el llamador. | Revalidación de ámbito y errores acotados. Copia bajo la misma raíz. Sin sustitución automática. |
| V · Pruebas | Regresión de A y B comprobada en Windows. | Pruebas primero, proceso hijo y criterios por plataforma definidos. Ejecución de C pendiente. |

El diseño satisface los cinco principios sin excepciones ni decisiones transversales nuevas. La constitución requiere aprobación de especificación y plan antes de implementar.

## Estructura del proyecto

### Documentación

En `specs/005-recuperacion-biblioteca/` quedan la [especificación](spec.md), [lista de calidad](checklists/requirements.md), [investigación](research.md), [modelo](data-model.md), [contrato](contracts/apertura.md) y [guía de validación](quickstart.md). El número 005 identifica el directorio de Spec Kit para la tarjeta **003-C**.

### Cambios previstos en packages/quetzia_storage

| Archivo | Responsabilidad |
| --- | --- |
| `lib/quetzia_storage.dart` | Dirigir apertura, diferenciar fases, entregar resultados y liberar recursos. |
| `lib/src/migrations.dart` | Separar clasificación de versión de la validación de estructura e insertar señales internas en copia y migración, sin editar los scripts históricos. |
| `lib/src/recovery.dart` | Centralizar motivos y acciones de apertura. Mantener el observador de prueba privado al adaptador, sin exportarlo. |
| `test/recovery_test.dart` y `test/recovery_probe.dart` | Matriz de errores y terminación de hijos. Reutilizar datos v1 y QZ-12 de A/B, extrayéndolos a fixtures compartidos solo si es necesario. |

## Secuencia de implementación propuesta

1. **US2 · Admisión.** Escribir primero las pruebas de rechazo. Reservar la ruta canónica y adquirir el bloqueo de A. Para apertura existente usar SQLite en solo lectura, consultar versión efectiva y validar catálogo, historial, integridad, claves y ámbito. Cerrar la sonda en todos los caminos. Abrir el escritor solo tras pasar, volver a comprobar versión y ámbito y validar el estado antes de configurar WAL o migrar. Si la versión cambió, detener la apertura. Mantener la creación exclusiva de A separada del reintento.
2. **US1 · Recuperación.** Cubrir los cuatro puntos de corte. En v1 reutilizar la copia de B fuera de la transacción, bajo bloqueo, y exigir verificación antes de aplicar cambios. Mantener script, historial y versión en una transacción. Tras confirmar, configurar el lector. Un error posterior no deshace una actualización confirmada. Si falla la reversión o es incierto el resultado, indicar revisión y revalidar en la próxima apertura.
3. **US3 · Diagnóstico.** Probar el contrato de errores antes de conectarlo. Mapear por causa tipada y fase, sin analizar cadenas de excepciones. Cerrar lector, escritor, bloqueo y reserva incluso con fallos encadenados. Probar contención en otro proceso y reabrir después de cada fallo.
4. **Regresión.** Ejecutar la [guía](quickstart.md) y documentar la revisión, los resultados y las limitaciones. Un fallo de plataforma pendiente impide afirmar cobertura completa.

## Riesgos y siguiente control

- La comprobación de integridad requiere recorrer datos. Evitar copias adicionales en v2 y registrar el coste observado sin fijar una cuota arbitraria.
- Los reintentos explícitos de v1 pueden acumular copias. Conservarlas evita borrar la única evidencia válida. No implementar purga o restauración en C.
- Si el sistema no permite leer el estado confirmado sin escritura, detenerse para revisión. No forzar una apertura ni eliminar el WAL.

Tras la aprobación, preparar la lista de riesgos, generar tareas trazables con Spec Kit y analizar su coherencia antes de implementar solo C. Coordinar revisión y evidencia del paquete por separado. El issue permanece abierto.
