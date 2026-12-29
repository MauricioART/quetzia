# Guía de validación · QUETZIA-005-A

[Especificación](spec.md) · [Contrato](contracts/perfiles.md) · [Modelo](data-model.md)

## Comprobaciones locales

Ejecutar en la raíz de la rama. Usar Python 3.11 o posterior, con `py -3` en Windows si corresponde.

```powershell
python scripts/validate.py
python .specify/scripts/python/check_prerequisites.py --json --require-spec --require-tasks --include-tasks
git diff --check
```

Estas comprobaciones validan la configuración y la localización de artefactos. La [evidencia](evidence.md) distingue las comprobaciones locales de las pendientes en otros sistemas.

## Preparación del ensayo

Usar una raíz temporal nueva por escenario, un reloj fijo y perfiles sintéticos distinguibles por identidad. Preparar dos versiones de una fuente local de control, una de ellas dañada, y una fuente ausente. Instrumentar aperturas, llamadas a red y almacén de credenciales, escrituras, confirmaciones y acciones de Inicio. Conservar para comparación la última selección, el conjunto de datos de #3 y los recibos y eventos de #4.

Desde `packages/quetzia_storage` con Dart 3.14.4, dependencias fijadas y SQLite disponible. La prueba de ciclo de vida compila una vez el proceso de control con `dart build cli` en un directorio temporal y lo ejecuta en cada punto de corte. En Windows crea una unión de directorio mediante PowerShell.

```powershell
dart pub get --offline --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test
dart analyze --fatal-infos
dart test test/profile_registry_test.dart test/profile_lifecycle_test.dart -j 1 -r expanded --chain-stack-traces
dart test -r expanded --chain-stack-traces
dart run test/profile_measure.dart
```

La medición genera 100 bibliotecas vacías. Al llegar a 1 y a 100, un proceso nuevo lista, reabre y cierra dos veces. Se registran microsegundos por operación, sin contar la compilación ni la creación del proceso. El primer acceso es frío para Dart. El sistema operativo puede mantener su caché de archivos.

## Matriz de aceptación

| Historia y trazabilidad | Acción | Resultado exigido |
| --- | --- | --- |
| US1 · FR-001/002 · SC-001 | Arrancar sin perfiles ni red. Consultar dos veces. Crear primero en modo vacío y después con la fuente instalada válida. | Cero perfiles antes de confirmar, cero conexiones o solicitudes de credenciales. Un par por alta. Ofrecer incorporar contenido o elegir una meta según los datos verificados. |
| US1 · FR-003 · SC-002 | Lanzar dos altas idénticas, perder la respuesta y repetir al arrancar. Cambiar nombre o versión con la misma clave. | Mismos IDs y recibo en cada éxito. Una única instalación. Conflicto ante carga cambiada. Una selección posterior se conserva al repetir la operación antigua. |
| US2 · FR-003/004 · SC-003 | Aplicar la tabla de cortes. Inyectar falta de espacio, catálogo ilegible, fallo del lector y fuente ausente o dañada. | Cero altas parciales visibles. Preservación de archivos confirmados y de la selección previa. La misma solicitud puede continuar tras resolver la causa. |
| US3 · FR-001/005/007 · SC-004 | Elegir entre dos nombres iguales, usar nombre con separadores, reabrir dos veces. Ensayar par cruzado, permiso retirado, enlace fuera de raíz, biblioteca ausente, histórica o futura. | El nombre nunca decide la ruta. Abrir solo el par permitido. La migración histórica preserva los controles. Una versión futura se rechaza antes del escritor. Denegaciones indistinguibles y sin datos ajenos. |
| US3 · FR-006/007 · SC-005 | Mantener la sesión en un proceso y competir en otro. Forzar salida del primero y volver a abrir con el segundo. | Un escritor y cero mutaciones del competidor mientras está ocupada. Tras liberar, abre con un solo despacho. Revisar que no se filtren nombres, rutas privadas ni texto de control. |

## Cortes de proceso

Terminar el proceso hijo en cada punto y comprobar el disco desde otro antes del reintento. Reabrir dos veces y contrastar IDs, estados, selección, número de instalaciones y hechos previos.

| Punto de corte | Comprobación |
| --- | --- |
| Antes y después de confirmar la reserva | Cero alta o una intención reanudable. |
| Tras crear el archivo, durante el esquema y tras confirmar antes del lector | Preparación privada recuperable. Una excepción en `readerReady` posterior al commit conserva el archivo confirmado. |
| Tras instalar contenido y antes de guardar `prepared` | Reconocer el recibo del propietario y evitar duplicar la instalación. |
| Antes y después de promover el directorio | Distinguir preparación de destino definitivo. Probar también ambas rutas presentes y ninguna. Conservar los casos ambiguos. |
| Antes de confirmar la preferencia y después de confirmar sin devolver respuesta | Selección anterior o nueva válida según el punto. El reintento conserva el único resultado. |
| Tras activar con entregas pendientes y al cerrar | Reanudar mediante #4 sin repetir efectos. Liberar las conexiones tras drenar operaciones admitidas. |

En Windows, macOS y Linux repetir con una cuenta estándar y el adaptador de directorios real. Registrar revisión, versiones, procedencia de la fuente, entorno, duración, número de aperturas y resultados por criterio. Verificar selección y acciones de recuperación mediante teclado y lector de pantalla cuando exista la interfaz. Los ensayos con directorio inyectado y fuente sintética deben identificarse como tales.

Para la primera alta, competir desde dos procesos antes de que exista el registro. Interrumpir al ganador antes de publicar el catálogo y después de publicarlo vacío. En ambos puntos el siguiente proceso debe recuperar una única inicialización válida y cero perfiles visibles hasta completar el alta. Repetir con un registro definitivo de cero bytes y con directorios de perfiles sin registro. Se exige conservar ambos casos para recuperación.
