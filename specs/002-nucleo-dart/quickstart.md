# Guía de verificación · QUETZIA-002-A

## Preparación

Usar Dart 3.14.4 y Chrome instalado. Desde el checkout de desarrollo, registrar `git rev-parse HEAD`, `dart --suppress-analytics --version`, el sistema y la versión de Chrome. Si el ejecutor no puede localizar Chrome, configurar `CHROME_EXECUTABLE` con la ruta del navegador.

## Comandos tras implementar

Desde `packages/quetzia_core`, resolver y comprobar el lockfile:

```text
dart --suppress-analytics pub get --enforce-lockfile
```

Desde `packages/quetzia_contracts`, resolver el manifiesto local:

```text
dart --suppress-analytics pub get
```

Ejecutar en ambos paquetes:

```text
dart --suppress-analytics format --output=none --set-exit-if-changed lib
dart --suppress-analytics analyze --fatal-infos
```

Ejecutar también desde `packages/quetzia_core`:

```text
dart --suppress-analytics format --output=none --set-exit-if-changed test
dart --suppress-analytics test -p vm
dart --suppress-analytics test -p chrome
```

Comprobar que los comandos devuelven código cero, el formato no cambia y ambas ejecuciones cubren los mismos casos de contratos y comparación. Revisar manifiestos e importaciones de producción para detectar dependencias o tipos de plataforma. Tratar el árbol integrado como evidencia de QUETZIA-002-B.

Registrar los códigos de salida, el número de casos por destino y cualquier limitación. Las pruebas de producto se ejecutarán al implementar la tarjeta.
