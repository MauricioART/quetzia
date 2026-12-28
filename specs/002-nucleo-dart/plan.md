# Plan de implementación · QUETZIA-002-A

**Rama** `feat/quetzia-002-a-nucleo-dart` · **Base** `87057f4` · **Fecha** 2026-12-28 (UTC) · [Especificación](spec.md)

## Resumen

Introducir contratos y puertos Dart reutilizables para lecturas y comandos, con un consumidor sintético que compruebe ambos. Incorporar el reloj inyectable y la comparación exacta común. La verificación integrada de umbral, orden y dependencias corresponde a QUETZIA-002-B.

## Contexto técnico

| Tema | Decisión propuesta |
| --- | --- |
| Lenguaje | Dart 3.14.4 a partir de QUETZIA-001-A. |
| Dependencias | SDK en ejecución; una dependencia interna de núcleo a contratos. `package:test` como dependencia de desarrollo del paquete que ejecuta la suite. |
| Superficie | Dos bibliotecas Dart con puertos tipados en el mismo proceso. |
| Datos | Valores inmutables y pruebas con datos sintéticos. Lecturas y comandos reciben metadatos diferentes. |
| Pruebas | Suite de contratos consumida desde fuera de la biblioteca, con los mismos casos en VM y Chrome. Formato y análisis de ambos paquetes. |
| Almacenamiento | La tarjeta define contratos. Los efectos y la recuperación durables corresponden a QUETZIA-004. |

## Comprobación constitucional

| Principio | Control aplicable |
| --- | --- |
| I · Trazabilidad | Tarjeta A, requisitos y aceptación vinculados al issue. La especificación y este plan quedan sujetos a aprobación humana antes de implementar. |
| II · Dominio modular | Dependencia unidireccional de núcleo a contratos. Los puertos pertenecen al núcleo y las firmas públicas transportan valores de dominio. |
| III · Determinismo | Reloj y datos de entrada fijos, revisiones explícitas y comparación exacta. Mismos resultados de prueba en VM y Chrome. |
| IV · Privacidad | IDs y datos de prueba sintéticos. Los contratos transportan el alcance y permiten a los propietarios aplicar sus validaciones de acceso. |
| V · Pruebas | TDD de contratos y comparación exacta, con resultados de formato, análisis y ejecución registrados en el incremento. |

El diseño propuesto satisface estos controles documentales. La evidencia de ejecución se obtiene durante la implementación.

## Estructura propuesta

```text
packages/
├── quetzia_contracts/
│   ├── pubspec.yaml
│   └── lib/quetzia_contracts.dart
└── quetzia_core/
    ├── pubspec.yaml
    ├── pubspec.lock
    ├── lib/quetzia_core.dart
    └── test/
        ├── contracts_test.dart
        ├── ports_test.dart
        └── exact_threshold_test.dart
```

`quetzia_contracts` contiene los valores públicos. `quetzia_core` consume esos valores, declara los puertos y contiene la comparación común. La suite usa las bibliotecas públicas de ambos paquetes. Los casos de uso de cada propietario se incorporarán con sus respectivas tarjetas.

## Artefactos de diseño

- [Decisiones investigadas](research.md)
- [Modelo de valores](data-model.md) y [contrato de los puertos](contracts/local-ports.md)
- [Guía de verificación](quickstart.md) y [tareas](tasks.md)
