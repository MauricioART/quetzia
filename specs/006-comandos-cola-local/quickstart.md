# Validación · QUETZIA-004-A

## Línea base comprobada el 28 de diciembre de 2026

Worktree independiente de `main` en `e4f4a15`, Windows x64, Python 3.14.5 y Dart 3.14.4. Se usaron los lockfiles existentes y bibliotecas sintéticas. Los resultados siguientes corresponden al código de QUETZIA-003 integrado.

| Comprobación | Resultado observado |
| --- | --- |
| `python scripts/validate.py` | 6 pruebas aprobadas, verificación de configuración y hashes, recorrido temporal de Spec Kit correcto. |
| `dart pub get --offline --enforce-lockfile` y `dart analyze --fatal-infos` | Correctos en núcleo y almacenamiento. |
| `dart test -p vm --reporter json` y `dart test -p chrome --reporter json` en el núcleo | 16 casos por destino, mismos archivos y nombres en los cuatro archivos, sin omisiones. |
| `dart test -r expanded --chain-stack-traces` en almacenamiento | 65 pruebas aprobadas en Windows, incluidos procesos hijos. |

El primer intento de almacenamiento no resolvió el host de la biblioteca nativa fijada por sqlite3. El compilador web tampoco pudo interpretar la ruta temporal del sandbox. Las repeticiones en el host terminaron correctamente. La [evidencia de otros sistemas](../005-recuperacion-biblioteca/evidence.md) pertenece a #3. La validación posterior de A consta en [evidence.md](evidence.md).

## Reproducir desde la raíz del worktree

Requisitos de escritorio con Python, Dart 3.14.4, Chrome y acceso a la caché de paquetes y biblioteca nativa. Si faltan dependencias de los lockfiles, usar `dart pub get --enforce-lockfile` con acceso autorizado. En Windows se puede sustituir `python` por `py -3`.

```powershell
python scripts/validate.py
python .specify/scripts/python/check_prerequisites.py --json --require-spec
Set-Location packages/quetzia_core
dart pub get --offline --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test
dart analyze --fatal-infos
dart test -p vm --reporter json
dart test -p chrome --reporter json
Set-Location ../quetzia_storage
dart pub get --offline --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test
dart analyze --fatal-infos
dart test -r expanded --chain-stack-traces
Set-Location ../..
git diff --check
```

## Matriz de aceptación de A

Usar directorios temporales independientes, reloj fijo, dos ámbitos y operaciones sintéticas. Para cada fila registrar el fallo inicial, el resultado tras implementar y el commit probado. Repetir almacenamiento en Windows y en la matriz Storage de Linux y macOS.

| Historia y criterio | Experimento | Resultado exigido |
| --- | --- | --- |
| US1 · FR-002 · SC-001 y SC-002 | Codificar el [ejemplo](contracts/comandos.md) sin salto final. Permutar mapas anidados, cambiar la revisión, ordenar y desordenar listas y variar datos de transporte. | VM y Chrome producen los mismos bytes. SHA-256 hexadecimal del ejemplo `b1923d0ca5f5f91ef7966c0a4988b2745972a181624cc107cc9a0b15afdeed06`. Solo los cambios semánticos alteran la huella. |
| US1 · FR-001 y FR-003 · SC-001 | Enviar dos creaciones simultáneas iguales, avanzar de R1 a R2, cerrar y repetir R1. Repetir con lote de políticas, incluidas entradas repetidas y selector desconocido. | Un recibo por operación. Resultado, avisos y fecha originales. La consulta conserva R2 y los selectores conservan su procedencia. |
| US1 · FR-001, FR-002 y FR-003 · SC-002 | Variar cuerpo, destino autorizado, revisión y tipo con igual clave. Usar otra clave obsoleta. Probar otro actor autorizado, intento ajeno, ámbito revocado y otra biblioteca. | Conflicto de idempotencia frente a conflicto de revisión. Claves independientes por actor y biblioteca. La denegación precede a la consulta del recibo. Verificar el orden con instrumentación interna. |
| US2 · FR-004 · SC-003 | Sobre el escritor real, declarar 0, 1 y 2 eventos con un propietario sintético. Inyectar rechazo tras mutar, fallo al insertar recibo, colisión del último evento, bloqueo y fallo en último elemento de lote. | Ningún estado parcial. La clave queda disponible tras la reversión. Al reintentar se confirma el conjunto completo una vez. |
| US2 · FR-004 y FR-005 · SC-003 | Terminar un proceso hijo tras la mutación, tras el recibo, tras el último evento y tras confirmar antes de responder. Reabrir dos veces y repetir con igual clave. | Antes de confirmar, cero efectos antes del reintento. Después, mismo recibo, IDs y posiciones originales. Se distingue la confirmación incierta de la reversión verificada. |
| US2 · FR-005 · SC-003 | Leer páginas de tamaño 1 con huecos y fechas iguales. Repetir desde 0 y consultar el final. Inspeccionar eventos y diagnósticos con valores privados centinela. | Mismo orden total sin consumo, última página vacía estable, rechazo de límites inválidos. Ningún centinela en sobres o errores. |
| US3 · FR-006 · SC-004 | Crear v3 vacía, abrir v1 con QZ-12 y v2 con políticas. Cortar durante cada paso y tras confirmar. Rechazar v4 solo en WAL y probar un recibo incompatible. | Copia verificada del origen al migrar, datos conservados en dos aperturas, historial exacto y cero eventos retroactivos. Versión futura intacta. El recibo ilegible jamás se reejecuta. |

La recuperación del evento en disco cubre A. La reanudación de entregas, la espera por predecesoras y la deduplicación de efectos pertenecen a B.
