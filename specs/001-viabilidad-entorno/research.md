# Investigación de QUETZIA-001-A

**Fecha** 2026-12-27 · **Revisión base** `9a11dc6db288775bccd9f061c1a60372b352ad79`
**Responsable** MauricioART · **Aceptación** [QUETZIA-001](https://github.com/MauricioART/quetzia/issues/1)

**Revisión de cierre** 2026-12-28 (UTC) · `main` en `157fad1f7d045512f1cd6fcc524fb1c874b5fbc3`.

## Hosts y compilación

El usuario confirmó la matriz de Windows 11 x64, macOS 15 arm64 y Ubuntu 24.04 LTS x64 el 27 de diciembre de 2026.

| Destino candidato | Evidencia observada | Ruta y siguiente comprobación |
|---|---|---|
| Windows 11 x64 | Host local 26H2, compilación 26300.10251. Flutter 3.50.4 y Dart 3.14.4. La plantilla y la prueba de plugins compilaron y abrieron en modo Release. | [Entorno T004](#ejecución-t004-en-windows-x64) · [Pruebas T007](#t007-en-windows-x64) · [Guía de Flutter para Windows](https://docs.flutter.dev/platform-integration/windows/setup) |
| macOS 15 arm64 | Runner `macos-15`, macOS 15.8.3 arm64, Xcode 16.4. La app Release universal arrancó en la sesión gráfica con `open -n`. | `flutter build macos --release`, verificación de arm64 y firma, y apertura con Launch Services. [Job final](https://github.com/MauricioART/quetzia/actions/runs/52205317439/job/161436358558) · [Guía de Flutter para macOS](https://docs.flutter.dev/platform-integration/macos/setup) |
| Ubuntu 24.04 LTS x64 | Runner `ubuntu-24.04`, Ubuntu 24.04.5 LTS x86_64. El binario Release abrió su ventana bajo X11 con Xvfb. | Clang, CMake, Ninja, pkg-config, GTK 3 y libsecret. `flutter build linux --release`, comprobación ELF y apertura con Xvfb y D-Bus. [Job final](https://github.com/MauricioART/quetzia/actions/runs/52205317439/job/161436358725) · [Guía de Flutter para Linux](https://docs.flutter.dev/platform-integration/linux/setup) |

## T005 y T006 en GitHub Actions

El 27 de diciembre de 2026 la API de Quetzia confirmó que Actions está habilitado y permite todas las acciones. El repositorio público tiene un workflow propio activo, `Governance`. GitHub ofrece las dos imágenes solicitadas para repositorios públicos. La primera ejecución obtuvo una máquina para cada destino. [Catálogo de runners](https://docs.github.com/en/actions/reference/runners/github-hosted-runners)

| Tarea | Etiqueta y arquitectura prevista | Evidencia de Quetzia | Compilación de la prueba |
|---|---|---|---|
| T005 | `macos-15`, arm64 | Runner asignado, macOS 15.8.3 arm64, Xcode 16.4. | Flutter generó una aplicación Release universal con arm64 y x86_64. La comprobación posterior con `lipo` falló por el orden de los argumentos. [Job macOS](https://github.com/MauricioART/quetzia/actions/runs/52168783739/job/161318709921) |
| T006 | `ubuntu-24.04`, x64 | Runner asignado, Ubuntu 24.04 x86_64. | Job exitoso. Se generó y verificó un ejecutable Release ELF x86-64 con SHA-256 `d4767aa9686fa44f2c3d226ef03d8d312f0a5a5902cb050a6c6dd314a12d9673`. [Job Ubuntu](https://github.com/MauricioART/quetzia/actions/runs/52168783739/job/161318709731) |

**Preparación local.** La rama aislada `ci/nexo-001-a-smoke`, commit `26e6bbd30b9542d6d66d6a27017015ff1b2be750`, contiene `.github/workflows/nexo-001-a.yml`, el manifiesto, el lockfile y el punto de entrada de la prueba con ruta de archivo portable. El workflow comprueba SO y arquitectura, verifica el SHA-256 de Flutter 3.50.4, exige el lockfile, compila en Release e inspecciona la arquitectura y el SHA-256 de cada ejecutable. Cada destino tiene un job independiente.

En Windows se generaron ambas plantillas mediante `flutter create --no-pub --platforms=linux,macos quetzia_smoke`. Tras crear las uniones NTFS locales para los plugins de Linux, `flutter pub get --enforce-lockfile --offline` conservó el lockfile de T007. `dart analyze lib/plugin_probe.dart`, la lectura del YAML y `bash -n` pasaron. El resultado corresponde a la preparación de las fuentes.

La rama se publicó con autorización. La credencial de GitHub CLI carecía del permiso `workflow`. Git Credential Manager permitió completar la publicación. Ambos jobs verificaron Flutter 3.50.4, usaron Dart 3.14.4, resolvieron las dependencias con el lockfile y pasaron el análisis Dart.

La corrección `db6d19d` puso el ejecutable antes de `-verify_arch arm64` en el comando de Xcode. La [segunda ejecución](https://github.com/MauricioART/quetzia/actions/runs/52169342019) terminó con ambos jobs exitosos. macOS esperó unos cinco minutos en cola antes de recibir un runner.

| Segundo intento | Resultado Release | SHA-256 del ejecutable |
|---|---|---|
| [macOS 15.8.3 arm64](https://github.com/MauricioART/quetzia/actions/runs/52169342019/job/161320517740) | 4 min 12 s. Aplicación Mach-O universal. `lipo` confirmó arm64. | `233b7ed67f5df46d671cf5dc1a9f402d1e8b62976efaa98453e359c8e70af344` |
| [Ubuntu 24.04.5 LTS x64](https://github.com/MauricioART/quetzia/actions/runs/52169342019/job/161320517434) | 2 min 9 s. Ejecutable ELF x86-64. | `d4767aa9686fa44f2c3d226ef03d8d312f0a5a5902cb050a6c6dd314a12d9673` |

**T005 y T006 completadas.** La [ejecución final](https://github.com/MauricioART/quetzia/actions/runs/52205317439) aprobó ambos jobs con el commit de prueba `3a7d81262ed1b462d432780360f0bb5dd6e4ce7f`. Cada job exigió el lockfile y volvió a compilar y abrir la aplicación Release. En macOS, `lipo` confirmó arm64 y `codesign` comprobó la firma antes de `open -n`. En Ubuntu, `file` confirmó ELF x86-64 y `xvfb-run -a dbus-run-session -- bash ../smoke/desktop-linux.sh` abrió la app y automatizó sus diálogos GTK. El SHA-256 de Ubuntu fue `d4767aa9686fa44f2c3d226ef03d8d312f0a5a5902cb050a6c6dd314a12d9673`. Los entornos observados fueron sesiones gráficas automatizadas de CI, con pantalla virtual en Ubuntu. [Resultados de escritorio](#t007-en-escritorios-de-macos-y-ubuntu)

## T007 en escritorios de macOS y Ubuntu

| Operación | Ubuntu 24.04 x64 con Xvfb | macOS 15 arm64 |
|---|---|---|
| `path_provider` | Escritura, lectura y limpieza correctas. | Escritura, lectura y limpieza correctas. |
| Drift y SQLite | SQLite 3.55.0 conservó el valor al reabrir la base. | SQLite 3.55.0 conservó el valor al reabrir la base. |
| `flutter_secure_storage` | Escritura, lectura, borrado y lectura posterior nula en GNOME Keyring. | Escritura, lectura, borrado y lectura posterior nula en el llavero local efímero. |
| `file_selector` | Los diálogos GTK permitieron guardar, abrir la muestra con contenido exacto y cancelar con resultado nulo. | Guardado, apertura con contenido exacto y cancelación con resultado nulo en los diálogos nativos. |
| `url_launcher` | Chrome confirmó que la pestaña cargó `https://example.com/` con el título «Example Domain». | Safari confirmó la URL exclusiva enviada por el plugin y el título «Example Domain». [Evidencia de extremo a extremo](#safari-de-extremo-a-extremo) |

En Ubuntu, el ejecutable Release abrió los diálogos nativos bajo X11 con Xvfb. Las siete comprobaciones automatizadas terminaron con `PASS`. La pantalla era virtual. [Job Ubuntu](https://github.com/MauricioART/quetzia/actions/runs/52170680562/job/161324877278)

En la repetición desde `main`, el lanzador abrió Chrome con un perfil temporal en Xvfb. El job consultó Chrome DevTools y exigió la URL exacta y el título esperado antes de aprobar la carga. [Verificación del navegador](https://github.com/MauricioART/quetzia/actions/runs/52178736640/job/161350849427)

El job final de Ubuntu del commit `3a7d812` repitió los siete `PASS` y registró `PASS browser_loaded https://example.com/ title=Example Domain`. El servicio GNOME Keyring y Chrome se ejecutaron en la misma sesión gráfica de prueba. [Job final de Ubuntu](https://github.com/MauricioART/quetzia/actions/runs/52205317439/job/161436358725)

En macOS, `open -n` inició `quetzia_smoke`. El primer intento terminó sin un registro de operaciones. En el segundo, System Events contó una ventana y la captura directa confirmó dos operaciones correctas y una fallida. El job terminó con código 1 tras intentar controlar los diálogos por teclado. El selector y el navegador quedaron por repetir en ese momento. [Primer job macOS](https://github.com/MauricioART/quetzia/actions/runs/52170680562/job/161324876969) · [Segundo job macOS](https://github.com/MauricioART/quetzia/actions/runs/52171449389/job/161327266202)

La repetición desde `main` añadió los permisos de Keychain Sharing y de lectura y escritura en archivos seleccionados. También amplió el registro de `PlatformException`. GitHub canceló ambos intentos de macOS tras unos 15 minutos en cola cada uno sin asignar un runner. [Permisos del llavero](https://pub.dev/packages/flutter_secure_storage) · [Permisos del selector](https://pub.dev/documentation/file_selector/latest/index.html) · [Primer intento](https://github.com/MauricioART/quetzia/actions/runs/52178736640/job/161350849790) · [Reintento](https://github.com/MauricioART/quetzia/actions/runs/52178736640/job/161356977881)

### Reintento con los permisos actualizados

Los dos jobs posteriores consiguieron un runner `macos-15` arm64 y compilaron la aplicación Release con los permisos actualizados. En ambos, `open -n` terminó con `RBSRequestErrorDomain` código 5 y `NSPOSIXErrorDomain` código 162 (`Launchd job spawn failed`). El registro identifica el fallo de arranque y deja pendiente su causa. El proceso de prueba quedó sin arrancar, por lo que el llavero, el selector y la carga de la página quedaron sin verificar con esta configuración. La comprobación añadida del título «Example Domain» tampoco llegó a ejecutarse. [Reintento](https://github.com/MauricioART/quetzia/actions/runs/52178736640/job/161379197866) · [Ejecución con comprobación de navegador](https://github.com/MauricioART/quetzia/actions/runs/52187548189/job/161379360532)

### Diagnóstico de firma y llavero en macOS

El error 162 apareció al añadir `keychain-access-groups` a la firma de la app de prueba. Apple clasifica ese permiso como restringido y exige un perfil de aprovisionamiento que lo autorice. Tras omitir el permiso de uso compartido, manteniendo App Sandbox y el permiso del selector, la misma prueba arrancó en macOS 15 arm64. La app de prueba solo necesita guardar un valor sintético local. [Documentación de Apple](https://developer.apple.com/documentation/technotes/tn3137-on-mac-keychains)

En la rama de CI, el commit `0238bf4` deja de solicitar Keychain Sharing y configura `MacOsOptions(usesDataProtectionKeychain: false)` para usar el llavero local. Mantiene App Sandbox y `com.apple.security.files.user-selected.read-write`. El job verifica la firma y los permisos efectivos antes de abrir la app. La prueba usa un llavero efímero en el runner, comprueba la lectura posterior al borrado y verifica los diálogos y el título del navegador. Este ensayo cubre el llavero local de la app de prueba. [Documentación del plugin](https://pub.dev/documentation/flutter_secure_storage_darwin/latest/) · [Ejecución de CI](https://github.com/MauricioART/quetzia/actions/runs/52189042014)

El primer job de la corrección se detuvo al intentar interpretar la salida de `codesign` como plist. Con `codesign --xml`, el siguiente job confirmó la firma, App Sandbox y el permiso de archivos seleccionados, y comprobó la ausencia de `keychain-access-groups`. La aplicación arrancó y repitió correctamente las pruebas de directorios y SQLite 3.55.0. El llavero efímero de esa ejecución devolvió `-60005` (autorización denegada). El diálogo de guardado devolvió una ruta que la prueba rechazó y la secuencia se detuvo antes de abrir el navegador. [Primer job](https://github.com/MauricioART/quetzia/actions/runs/52189042014/job/161384131591) · [Arranque verificado](https://github.com/MauricioART/quetzia/actions/runs/52190123584/job/161387614393)

El commit `e4558be` creó el llavero de prueba en la ubicación estándar `Library/Keychains` del runner y llevó explícitamente el selector a la carpeta de la muestra antes de guardar. GitHub canceló el primer intento por falta de máquina. En el segundo, pasó el ciclo del llavero local (crear, leer, borrar y leer `null`). También pasaron guardar, reabrir el archivo con su contenido exacto y cancelar con resultado nulo. `canLaunchUrl` y `launchUrl` devolvieron `true`. La consulta del título de ventana mediante System Events agotó su espera sin acreditar la carga. [Cancelación por capacidad](https://github.com/MauricioART/quetzia/actions/runs/52190826960/job/161389886452) · [Llavero y selector verificados](https://github.com/MauricioART/quetzia/actions/runs/52190826960/job/161395622902)

El job del 28 de diciembre de 2026 (UTC), commit `0e3c4f2`, pasó en macOS 15.8.3 arm64 con Xcode 16.4. Verificó la firma, el arranque y las siete operaciones de la app. El ejecutable Release tuvo SHA-256 `4a909fed90e3b08c4171b17133e92bcfbdad5d9b19fcaf7c9ce2fd512f7807ed`. Launch Services identificó Safari como manejador HTTPS. El plugin informó que entregó la URL, pero esa ejecución solo confirmó la carga en una instancia independiente de Chrome. Ubuntu también pasó la repetición. [Job macOS](https://github.com/MauricioART/quetzia/actions/runs/52194242876/job/161400851118) · [Job Ubuntu](https://github.com/MauricioART/quetzia/actions/runs/52194242876/job/161400850846)

### Safari de extremo a extremo

La prueba de macOS usa una URL exclusiva por ejecución. El código Dart la entrega a `url_launcher` y la verificación busca esa misma URL y el título «Example Domain» en Safari. El workflow no abre la URL por su cuenta ni acepta evidencia de otro navegador.

En el primer ensayo Safari figuró como manejador HTTPS y el plugin informó `launchUrl=true` para `https://example.com/?quetzia_t007=52200463077-1`. Las siete operaciones de la app pasaron. Safari agotó el tiempo de espera en las doce consultas AppleEvent (`-1712`) y no se pudo confirmar la carga. [Primer ensayo en Safari](https://github.com/MauricioART/quetzia/actions/runs/52200463077/job/161420823567)

En el segundo ensayo, el reconocimiento de texto de la captura del runner observó una solicitud del sistema para permitir el control de Safari mediante AppleEvents. Además, el script de accesibilidad falló al compilar con `-2741` por usar una palabra reservada como variable. Se corrigió el script y se retiró la consulta directa a Safari. La siguiente comprobación usa System Events para leer el título de la ventana y la URL accesible. [Diagnóstico en CI](https://github.com/MauricioART/quetzia/actions/runs/52201377597/job/161423718552)

GitHub canceló el primer intento por accesibilidad al no asignar un runner. En el reintento, System Events observó que la ventana de Safari pasó de «Untitled» a «Example Domain» después de la llamada del plugin. La captura mostró `example.com`, pero la lectura por accesibilidad no recuperó la URL completa con el identificador `52202715876-2`. [Cancelación por capacidad](https://github.com/MauricioART/quetzia/actions/runs/52202715876/job/161428009426) · [Título observado en Safari](https://github.com/MauricioART/quetzia/actions/runs/52202715876/job/161433909123)

**Resultado final.** En macOS 15.8.3 arm64, el job `161436358558` del commit `3a7d812` registró `PASS url_launcher` con `https://example.com/?quetzia_t007=52205317439-1`. Safari mostró primero la URL y luego «Example Domain». System Events confirmó la coincidencia exacta de la dirección y el título en la pestaña abierta. El script leyó la dirección de esa pestaña sin emitir otra navegación. Pasaron las siete operaciones de la app y la comprobación adicional de Safari. El ejecutable Release tuvo SHA-256 `f9ad0cd9c7d0227ae78f8c1b7384423a849c789fa1714b1e4e7786652cd300fb`. [Job final de macOS](https://github.com/MauricioART/quetzia/actions/runs/52205317439/job/161436358558)

## Ejecución T004 en Windows x64

El 27 de diciembre de 2026 se preparó Flutter 3.50.4 estable en la caché local del worktree desde la etiqueta oficial, revisión `fd84ba6db81a704a5cc59ea539c3ecc244c930b3`, motor `9cd60c2018612c4602571f959abc20236181c996`. El ZIP de Dart 3.14.4 x64 se recuperó en tramos tras detenerse la descarga completa y se verificó contra el hash publicado por Google Cloud Storage. Se usó la ruta explícita de Flutter. Se instalaron Visual Studio Build Tools 2026 18.13.2 (18.13.12514.329), la carga de C++, ATL y Windows SDK 10.0.26100.0. El instalador terminó con código 0 sin requerir reinicio.

| Comprobación | Resultado observado |
|---|---|
| `flutter --no-version-check --version` | Flutter 3.50.4 estable, Dart 3.14.4 y DevTools 2.61.0. |
| `flutter --no-version-check doctor -v` y `flutter --no-version-check devices` | Windows, Build Tools, SDK y dispositivo `windows-x64` detectados. Avisos por SDK fuera de PATH y Android SDK ausente. |
| `flutter --no-version-check create --platforms=windows quetzia_smoke` y `flutter --no-version-check pub get` | Proyecto de plantilla generado y dependencias resueltas. |
| `flutter --no-version-check build windows --release` | Código 0. La fase de compilación informó 97,8 s y generó `build/windows/x64/runner/Release/quetzia_smoke.exe`. SHA-256 del ejecutable `97fd7f99c0170c99f31c932616ce5e86f8946e92e553669754f7805a65d7a286`. |
| Apertura del ejecutable Release | `Start-Process` abrió `quetzia_smoke` en la sesión de escritorio 1. Se observó una ventana principal con ese título y el proceso seguía activo tras la comprobación. |

La ejecución T004 corresponde a la plantilla inicial. T007 recompiló el mismo proyecto con otro punto de entrada. Los archivos de trabajo y el ejecutable están en la caché local, excluida de Git.

## T007 en Windows x64

**Resultado del 27 de diciembre de 2026.** La segunda ejecución de `quetzia_smoke` pasó las siete comprobaciones en el host de T004. Se usó el mismo binario Release en ambos intentos. El análisis de `lib/plugin_probe.dart` terminó sin incidencias y la compilación con los plugins tardó 69,2 s. [Pasos para repetir la prueba](quickstart.md#repetir-t007-en-windows)

| Operación | Dependencia directa | Implementación en Windows | Resultado observado |
|---|---|---|---|
| Directorio de datos | `path_provider 2.1.6` | `path_provider_windows 2.3.1` | Escritura, lectura y limpieza de una muestra en el directorio de soporte de la aplicación. |
| Persistencia | `drift 2.36.0`, `sqlite3 3.9.4` | `sqlite3.dll`, motor **3.55.0** | Tras cerrar y reabrir la base en disco, la consulta devolvió el valor sintético original y la versión del motor. |
| Almacén seguro | `flutter_secure_storage 11.2.0` | `flutter_secure_storage_windows 4.2.2` | Se creó y leyó una entrada sintética con clave única. Tras borrarla, la lectura devolvió `null`. |
| Guardar | `file_selector 1.1.0` | `file_selector_windows 0.9.3+6` | El diálogo devolvió la ruta elegida y la prueba escribió `quetzia-t007.txt`. |
| Abrir | `file_selector 1.1.0` | `file_selector_windows 0.9.3+6` | Se seleccionó la muestra en el diálogo nativo. Coincidieron la ruta y el contenido exacto `quetzia-sample`. |
| Cancelar | `file_selector 1.1.0` | `file_selector_windows 0.9.3+6` | Al pulsar Cancelar en el segundo diálogo Abrir, `openFile()` devolvió `null`. |
| HTTPS externo | `url_launcher 6.3.3` | `url_launcher_windows 3.1.7` | `canLaunchUrl` y `launchUrl` devolvieron `true`. Se verificó en Microsoft Edge la página «Example Domain» con la dirección `https://example.com/`. |

**Resolución y avisos.** Se contrastó `flutter pub deps --json` con `pubspec.lock`. Entre las dependencias transitivas figuran `jni 1.3.0`, `win32 6.4.0`, `ffi 2.2.0`, `cross_file 0.3.5+5` y `native_toolchain_c 0.19.7`. Se encontraron los 15 nombres de paquete de esta sección en `data/flutter_assets/NOTICES.Z` del artefacto. Los archivos de licencia de Drift y sqlite3 indican MIT. Los cuatro plugins y sus implementaciones Windows usan BSD-3-Clause. Queda pendiente la revisión integral de redistribución.

### Incidencias y resolución

- **Enlaces de plugins.** `flutter pub add` resolvió las versiones y después falló con `Building with plugins requires symlink support`. Se crearon uniones NTFS locales a las cinco carpetas de la caché indicadas en [la guía](quickstart.md#repetir-t007-en-windows). `flutter pub get --offline` terminó con código 0. El host puede volver a requerir esas uniones al regenerar la carpeta efímera.
- **Enlazado.** La plantilla de T004 mantenía abierto `quetzia_smoke.exe` y provocó `LNK1104`. Al cerrar la instancia anterior se pudo generar el ejecutable con los plugins.
- **Diálogo interrumpido.** El primer registro indicó `FAIL file_selector.open StateError unexpected selection`. La prueba agrupa cancelación y ruta distinta en ese error. El segundo intento partió de otra carpeta temporal y confirmó la apertura y la cancelación por separado.

### Identificación de la ejecución

| Archivo | SHA-256 |
|---|---|
| `pubspec.lock` | `3b24aad03d386cede97200306bd5e73c4823185c1e907219ef40a48a757e825f` |
| `lib/plugin_probe.dart` | `68668f24093c5b44e50d0b782be92dfb3fd22231eefc8e3df9cc260e5585f113` |
| `build/windows/x64/runner/Release/quetzia_smoke.exe` | `89668434351710bf571c8648aa10ca2f375f03cdca71e8aec04a611d1f4963ba` |

## Versiones y licencias candidatas

Los índices oficiales del SDK coinciden en **Flutter 3.50.4 con Dart 3.14.4**. Los metadatos de pub.dev confirman los mínimos indicados y que Drift 2.36.0 admite `sqlite3 ^3.4.0`. La resolución y las operaciones se verificaron en los tres destinos. [Archivo de Flutter](https://docs.flutter.dev/install/archive) · [Licencia del SDK](https://github.com/flutter/flutter/blob/3.50.4/LICENSE)

| Capacidad | Versión candidata y licencia directa | Comprobación por plataforma |
|---|---|---|
| SQLite local | Drift 2.36.0 y bindings `sqlite3` 3.9.4, ambos MIT con Dart ≥3.10. El motor SQLite se publica en dominio público. [Drift](https://pub.dev/packages/drift/versions/2.36.0/license) · [Bindings](https://pub.dev/packages/sqlite3/versions/3.9.4/license) · [SQLite](https://sqlite.org/copyright.html) | Confirmar que la biblioteca se empaqueta y que un archivo SQLite conserva un dato sintético tras reabrir. Registrar `sqlite_version()`. |
| Directorios | `path_provider` 2.1.6, BSD-3-Clause, Flutter ≥3.38 y Dart ≥3.10. [Paquete](https://pub.dev/packages/path_provider/versions/2.1.6) | Resolver el directorio de datos de la aplicación y comprobar escritura en los tres destinos. |
| Archivos | `file_selector` 1.1.0, BSD-3-Clause, Flutter ≥3.35 y Dart ≥3.9. [Paquete](https://pub.dev/packages/file_selector/versions/1.1.0) | Abrir, guardar y cancelar con el diálogo nativo. Verificar permisos de archivos elegidos por el usuario en macOS si se activa el sandbox. |
| Navegador | `url_launcher` 6.3.3, BSD-3-Clause, Flutter ≥3.41 y Dart ≥3.11. [Paquete](https://pub.dev/packages/url_launcher/versions/6.3.3) | Abrir una URL HTTPS de prueba y observar el resultado. |
| Almacén de credenciales | `flutter_secure_storage` 11.2.0, BSD-3-Clause, Flutter ≥3.19 y Dart ≥3.8. [Paquete](https://pub.dev/packages/flutter_secure_storage/versions/11.2.0) | Escribir, leer y borrar un valor sintético. Comprobar Keychain en macOS, ATL en Windows y libsecret con servicio disponible en Linux, según las dependencias resueltas. |

## Lockfile y avisos de licencia

Los jobs de macOS y Ubuntu resolvieron con `flutter pub get --enforce-lockfile`. El `pubspec.lock` de la rama de prueba y el usado en Windows tienen el mismo SHA-256 `3b24aad03d386cede97200306bd5e73c4823185c1e907219ef40a48a757e825f`. El lockfile fija las implementaciones nativas.

| Plugin | macOS arm64 | Ubuntu x64 |
|---|---|---|
| `path_provider` | `path_provider_foundation 2.6.1` | `path_provider_linux 2.2.3` |
| `file_selector` | `file_selector_macos 0.9.5+2` | `file_selector_linux 0.9.4+1` |
| `url_launcher` | `url_launcher_macos 3.2.6` | `url_launcher_linux 3.2.3` |
| `flutter_secure_storage` | `flutter_secure_storage_darwin 0.4.3` | `flutter_secure_storage_linux 3.0.3` |

Se regeneró `NOTICES.Z` localmente con el generador de bundles de Flutter 3.50.4 (`AssetBundleFactory`, usando el mismo lockfile) para `windows_x64`, `darwin` y `linux_x64`. En cada salida se comprobaron las entradas exactas de los seis paquetes directos y las cuatro implementaciones nativas del destino. Los tres avisos regenerados y el archivo del Release de Windows dieron el mismo SHA-256 `4eca7c8db8d507b837c4476ae287da993014f70b21a904246c5f811d421d1f97`. Los jobs de macOS y Ubuntu no conservaron sus bundles como artefactos. Para esos destinos la verificación se hizo sobre los avisos regenerados. La auditoría de redistribución sigue pendiente antes de distribuir.

## Conector de suscripción

**T009 bloqueada por licencia y acceso de prueba.** La ruta documentada de Sign in with ChatGPT permite solicitar uso del plan Plus o Pro para peticiones elegibles de Responses API en aplicaciones de código abierto alojadas localmente. La consulta `gh api repos/MauricioART/quetzia/license --jq .license.spdx_id` devolvió HTTP 404. La revisión de `main` carece de archivo de licencia y MauricioART indicó que la licencia y el acceso de prueba siguen pendientes. Quedan por verificar elegibilidad, autorización, inferencia con cargo al plan y revocación. Este estado documenta el impedimento requerido por SC-003. [Flujo oficial](https://developers.openai.com/siwc/token-sharing-open-source) · [Inicio rápido](https://developers.openai.com/siwc/quickstart)

## Decisiones y capacidad

**T010 completada.** MauricioART confirmó 56 h semanales. El repositorio es público y los jobs usaron runners estándar cubiertos por GitHub Actions. Las pruebas se completaron sin gastos adicionales identificados. MauricioART evaluará y aprobará cualquier gasto futuro antes de contratarlo. [Facturación y uso de GitHub Actions](https://docs.github.com/en/actions/concepts/billing-and-usage)

| Pendiente | Responsable | Siguiente acción |
|---|---|---|
| Suscripción | MauricioART | Decidir la licencia y confirmar elegibilidad y acceso de prueba antes de evaluar autorización, inferencia y revocación. |
| Configuración definitiva y distribución | MauricioART | Resolver las versiones definitivas y revisar licencias transitivas y requisitos de firma antes de distribuir. |

## Revisión de aceptación

- **FR-001 y SC-001.** El inventario acredita acceso, compilación y apertura en Windows 11 x64, macOS 15 arm64 y Ubuntu 24.04 x64.
- **FR-002 y SC-002.** Están registradas las revisiones, rutas de compilación, versiones, pruebas de plugins y limitaciones de las sesiones de CI. El arranque 162 de macOS quedó resuelto en el entorno de prueba usando el llavero local sin Keychain Sharing.
- **FR-003 y SC-003.** La capacidad y el coste de los runners utilizados están documentados. El conector tiene un bloqueo, responsable y siguiente acción. El criterio del issue admite registrar la falta de evidencia de suscripción.
- **T011 completada.** MauricioART aprobó el inventario técnico y confirmó la sección «Reglas operativas» de la «Guía de integración e implementación» v1.0, del 10 de diciembre de 2026, como referencia de la tarjeta A. Aceptó el cierre del inventario con T009 bloqueada. El estudio de credenciales e intercambio portable corresponde a la tarjeta B.
