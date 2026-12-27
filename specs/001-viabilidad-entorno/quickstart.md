# Prueba de entorno de QUETZIA-001-A

1. Preparar un host de la [matriz](research.md#hosts-y-compilación). Instalar la versión candidata desde el [archivo de Flutter](https://docs.flutter.dev/install/archive) junto con las herramientas nativas indicadas para ese sistema.
2. Registrar la revisión de Quetzia, el SO, la arquitectura y la salida de `flutter --version`, `flutter doctor -v` y `flutter devices`.
3. Desde una carpeta de trabajo temporal, generar un proyecto de prueba. Usar el mismo valor para `<plataforma>` en cada comando, entre `windows`, `macos` y `linux`.

   ```text
   flutter create --platforms=<plataforma> quetzia_smoke
   cd quetzia_smoke
   flutter pub get
   flutter build <plataforma>
   flutter run -d <plataforma>
   ```

4. Registrar el resultado de compilación y confirmar que se abre la ventana en la sesión de escritorio. Guardar ruta del artefacto y cualquier error reproducible.
5. En ese proyecto temporal, resolver las versiones exactas de la [matriz de plugins](research.md#versiones-y-licencias-candidatas). Usar `flutter pub deps` y conservar el lockfile de prueba. Registrar avisos de licencia, dependencias nativas y resultados de las operaciones de la matriz.
6. Anotar para cada comprobación el comando, resultado observado, fecha y siguiente acción. Para suscripción, conservar solo resultados y fallos depurados de credenciales y datos de cuentas.

## Repetir T007 en Windows

La prueba preparada está en `.cache/2026-12-27-windows/quetzia_smoke` del worktree local. Requiere el punto de entrada `lib/plugin_probe.dart`, su `pubspec.lock` y los paquetes descargados. Cerrar las instancias de `quetzia_smoke` antes de compilar. Desde la raíz del worktree, ejecutar en PowerShell cada paso y comprobar que termina correctamente.

```powershell
$cachePrueba = (Resolve-Path '.cache/2026-12-27-windows').Path
$env:PUB_CACHE = Join-Path $cachePrueba 'pub-cache'
$env:Path = (Join-Path $cachePrueba 'flutter-source/bin') + ';' + $env:Path
Set-Location -LiteralPath (Join-Path $cachePrueba 'quetzia_smoke')
flutter --no-version-check pub get --offline
flutter --no-version-check pub deps --json
dart analyze lib/plugin_probe.dart
flutter --no-version-check build windows --release --no-pub -t lib/plugin_probe.dart
Start-Process -FilePath '.\build\windows\x64\runner\Release\quetzia_smoke.exe'
```

Si Flutter indica que faltan enlaces simbólicos, revisar `plugins.windows` en `.flutter-plugins-dependencies`. En el host de prueba se usó `New-Item -ItemType Junction` para vincular cada nombre de `windows/flutter/ephemeral/.plugin_symlinks/` con su carpeta resuelta bajo `$env:PUB_CACHE/hosted/pub.dev/`. Se vincularon `file_selector_windows`, `flutter_secure_storage_windows`, `jni`, `path_provider_windows` y `url_launcher_windows`. Repetir `pub get --offline` antes de compilar.

1. En Guardar como, aceptar `quetzia-t007.txt` en la carpeta temporal propuesta.
2. En Abrir, seleccionar ese archivo. En el siguiente diálogo, pulsar Cancelar.
3. Confirmar que el navegador externo carga `https://example.com/`. Volver a la ventana de la prueba y comprobar las siete líneas `PASS`. El registro de cada ejecución queda en su carpeta `%TEMP%\quetzia_t007_*\results.log`. Compararlo con los [resultados de Windows](research.md#t007-en-windows-x64).
