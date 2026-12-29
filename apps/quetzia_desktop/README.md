# Quetzia · Prototipo de escritorio 006-A

[Diseño y alcance](../../specs/010-navegacion-temas/plan.md) · [Validación QZ-10](../../specs/010-navegacion-temas/quickstart.md)

Usa Flutter 3.50.4 con Dart 3.14.4 y las herramientas de compilación del escritorio actual. Desde este directorio, prepara las dependencias y ejecuta la aplicación.

```powershell
flutter pub get --enforce-lockfile
flutter run -d windows
```

En otros hosts, sustituye el destino por el identificador de escritorio de `flutter devices`. La validación de la matriz completa corresponde a 006-C. La preparación inicial de herramientas y SQLite puede requerir red.

## Recorrido

1. Usa un nombre sintético para crear un perfil local. Abre **El viaje del agua** y elige **Estudiar ahora**.
2. Avanza al segundo bloque. Selecciona **Ver por qué**, abre **Detalle** y pulsa Escape dos veces.
3. En **Ajustes**, elige Sistema, Claro u Oscuro. Vuelve a la lectura. La cabecera permite cambiar o crear perfiles y la navegación se pliega por debajo de 900 unidades.
4. Cierra y vuelve a abrir la aplicación. En **Hoy**, usa **Continuar**. Al reiniciar se vuelve al tema del sistema.

El ejecutable usa una carpeta exclusiva para este prototipo en la cuenta local, junto a la raíz de perfiles de #5, con el sufijo `-Quetzia-006-A`. Allí permanecen los perfiles de prueba y las posiciones confirmadas. Las pruebas automáticas usan directorios temporales independientes. El tema, el idioma de estudio y la zona sugerida se conservan en memoria. La interfaz y el contenido de muestra están en español.

Los ejemplos no generan progreso académico. Plan, Progreso, Mapa y Tutor muestran los límites del prototipo. La importación y la custodia de credenciales pertenecen a B. No se necesita proveedor de IA.
