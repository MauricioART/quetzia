# Investigación · QUETZIA-005-B

2026-12-29 · [Base 61174db](https://github.com/MauricioART/quetzia/commit/61174dbd6b57ff2ef34401e13f33399ee4451413) · [Coordinación](https://github.com/MauricioART/quetzia/issues/5#issuecomment-8191588367)

## Fuentes y disponibilidad

La consulta selectiva de #5, actualizada a las 16:05 UTC, coincide con el paquete asignado a MauricioART. GitHub confirma #3 completado y #68 integrado desde `a355adc` con seis checks aprobados, incluidos [Ubuntu](https://github.com/MauricioART/quetzia/actions/runs/52555673214/job/162609340889) y [macOS](https://github.com/MauricioART/quetzia/actions/runs/52555673214/job/162609341647). Las [pruebas de Windows](../008-perfil-local/evidence.md) y la matriz acreditan el adaptador de A. Sigue pendiente el recorrido de escritorio con contenido distribuido.

Se consultaron las secciones locales autorizadas sobre perfiles, bibliotecas y arranque de Almacenamiento, Interacciones del sistema y Diseño técnico. La plataforma abre y verifica el par. Experiencia conserva la navegación por ámbito y versión, elimina vistas antiguas y consulta Inicio sin alterar el aprendizaje. El [ADR 0002](../../docs/adr/0002-credenciales-y-portabilidad.md) permite estudiar con servicios externos ausentes. El [ADR 0003](../../docs/adr/0003-identidad-comandos.md) fija la identidad de las escrituras durables.

## Decisiones propuestas

| Evidencia en la base | Decisión y motivo |
| --- | --- |
| [Coordinador](../../packages/quetzia_storage/lib/src/profile_coordinator.dart) expone una sesión con almacén y serializa cierre y selección por separado. | Integrar el cambio como una operación. Dos invocaciones públicas consecutivas permiten intercalar una tercera. Reservar la transición antes de la primera espera y usar las funciones internas de apertura. |
| [Almacén](../../packages/quetzia_storage/lib/quetzia_storage.dart) comprueba el contexto antes de reutilizar vistas. Su contador de caché también cambia con escrituras normales. | Crear una identidad efímera por apertura. Comparar únicamente IDs falla al volver al mismo perfil. Usar el contador de caché para este fin cancelaría consultas válidas tras guardar. |
| [Políticas](../../packages/quetzia_storage/lib/src/policy_repository.dart) y [despacho](../../packages/quetzia_storage/lib/src/dispatch.dart) tienen caminos independientes. Una llamada externa puede terminar después del cierre. | Comprobar la sesión también en esos caminos y ligar consumidores a su origen. Esperar indefinidamente al proveedor impediría cambiar sin conexión. Conservar el protocolo de reintento de #4. |
| El registro v1 solo organiza perfiles. La [biblioteca v4](../../packages/quetzia_storage/lib/src/schema_v4.dart) ya protege las escrituras y los recibos. | Añadir una posición en la biblioteca para que siga su bloqueo, su copia y su ámbito. Un archivo adicional exigiría reconciliar dos confirmaciones. Guardar historial para buscar otra posición ampliaría los datos retenidos. |
| Falta un propietario integrado de contenido que resuelva bloques y permisos. | Inyectar resolución local con referencias verificables y pruebas sintéticas. Una huella de instalación prueba integridad del paquete y resulta insuficiente para conceder permiso sobre un bloque. Sin resolución fiable se mantiene la entrada normal de A. |

La vigencia de un permiso sin conexión depende de las revisiones locales disponibles. Una revocación ya conocida invalida la oferta de inmediato. Un permiso vencido o indeterminado impide resolver contenido.
