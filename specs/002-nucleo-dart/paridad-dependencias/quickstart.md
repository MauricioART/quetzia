# Repetir la verificación · QUETZIA-002-B

Usar Dart 3.14.4 y Chrome. La [guía de A](../quickstart.md) recoge el entorno, el lockfile y la ruta temporal en Windows.

Ejecutar en `packages/quetzia_contracts`.

```text
dart --suppress-analytics pub get
dart --suppress-analytics pub deps --no-dev
dart --suppress-analytics format --output=none --set-exit-if-changed lib
dart --suppress-analytics analyze --fatal-infos
```

Ejecutar en `packages/quetzia_core`.

```text
dart --suppress-analytics pub get --enforce-lockfile
dart --suppress-analytics pub deps --no-dev
dart --suppress-analytics format --output=none --set-exit-if-changed lib test
dart --suppress-analytics analyze --fatal-infos
dart --suppress-analytics test -p vm --reporter json
dart --suppress-analytics test -p chrome --reporter json
```

Conservar los informes JSON por separado. Comparar para cada destino los nombres de las pruebas visibles, agrupados por archivo, y comprobar que todas terminan en éxito y sin omisiones.

Enumerar las fuentes y sus directivas de producción desde la raíz.

```text
git ls-files packages/quetzia_contracts/lib packages/quetzia_core/lib
git grep -n -E '^[[:space:]]*(import|export|part)[[:space:]]' -- packages/quetzia_contracts/lib packages/quetzia_core/lib
python scripts/validate.py
```

Revisar las URI de todas las directivas, incluidas variantes condicionales si existen, y las firmas públicas. El árbol esperado contiene solo `quetzia_core → quetzia_contracts` y la revisión de fuentes confirma el límite del SDK. El manifiesto del núcleo clasifica `test` como dependencia de desarrollo.
