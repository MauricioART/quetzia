# Constitución de Quetzia

## Core Principles

### I. Trazabilidad del producto y especificaciones verificables
El backlog existente NEXO identifica paquetes, tarjetas, dependencias y criterios de aceptación. Cada cambio de comportamiento DEBE vincular el issue y las referencias aprobadas de diseño, explicitar requisitos, límites y escenarios comprobables. Las especificaciones, planes y tareas son ejecutables y revisables; una contradicción entre artefactos o una referencia normativa faltante debe resolverse antes de implementar. No se relajan requisitos para hacer pasar una prueba.

### II. Dominio modular, contratos explícitos y mínimo acoplamiento
El núcleo Dart DEBE ser independiente de Flutter, IO y Drift, conforme a NEXO-002; las integraciones y persistencia se implementan mediante puertos/adaptadores. Los contratos de lectura y comandos durables son distintos. Cada cambio debe preservar compatibilidad o presentar una decisión aprobada y una migración. Mantener la solución mínima que satisface el diseño; justificar nuevas dependencias y abstraer solo con evidencia de necesidad.

### III. Integridad, determinismo y evidencia de aprendizaje
Los hechos críticos, artefactos de trabajo reanudable y cachés tienen ciclos diferentes. Preservar historial, identidad, procedencia, revisiones y restricciones al corregir/importar/restaurar. Los resultados de dominio, orden y calendario deben ser reproducibles con reloj y datos controlados, con paridad VM/Chrome cuando corresponda. No inferir evidencia, permisos, dominio ni revisiones ausentes; no contar stubs como capacidades aceptadas.

### IV. Privacidad, seguridad y operación local
La aplicación local debe poder operar sin proveedor de IA cuando el diseño lo exija. Mínimo privilegio, aislamiento de perfiles, consentimiento comprobable, revocación y validación de datos en fronteras de confianza son obligatorios. No incluir secretos ni datos de alumnos en el repositorio, logs o artefactos de prueba. Cambios de persistencia deben probar recuperación y preservar los datos; operaciones externas o destructivas requieren autorización. No declarar conectores de suscripción disponibles sin verificar elegibilidad, inferencia y revocación.

### V. Pruebas primero y entrega comprobable
Cada historia DEBE tener escenarios de aceptación y tareas de prueba explícitas. Usar TDD (prueba falla, implementación mínima, prueba pasa, refactorización) para lógica crítica de dominio, autorización, migraciones y contratos de integridad; añadir pruebas de regresión para defectos. Incluir pruebas unitarias, de contratos e integración según riesgo, y pruebas de interfaz/accesibilidad y multiplataforma según criterios aplicables. La CI no sustituye pruebas funcionales ni evidencia de aceptación: no ignorar fallos, desactivar controles o afirmar soporte sin ejecutarlo.

## Restricciones de tecnología y alcance

- Referencias de base: backlog NEXO, documentos técnicos aprobados y ADRs. Quetzia contempla Dart/Flutter, SQLite y destinos de escritorio; versiones exactas de SDK, hosts, plugins, licencias y comandos se resuelven en NEXO-001/002, no se presuponen aquí.
- Mantener accesibilidad, operación sin red y recuperación donde corresponda; comprobar las plataformas y casos especificados, reportando expresamente lo no verificado.
- Separar el uso de IA para desarrollar el software de los conectores de IA del producto. No introducir dependencia de un proveedor para funciones locales que deban ser independientes.

## Flujo de desarrollo y controles de calidad

1. Verificar dependencias y seleccionar un paquete/tarjeta NEXO delimitado.
2. Para nueva funcionalidad: Specify y Clarify cuando haya incertidumbre; Plan con control constitucional; Checklist según riesgo; Tasks con pruebas; Analyze antes de implementar. Obtener aprobación humana en especificación y plan de cambios sustantivos.
3. Implementar incrementos verificables; actualizar `tasks.md` solo con evidencia real. Converge para detectar brechas antes del PR final, seguido de revisión independiente y comprobaciones.
4. Para defectos, reproducir, corregir y probar regresión; para cambios mecánicos sin cambio semántico, permitir flujo directo con pruebas pertinentes.
5. Entregar por PR, con evidencia de las verificaciones y riesgos pendientes. Revisar contratos, seguridad y compatibilidad. No cerrar paquetes parcialmente satisfechos.

## Governance

Esta constitución complementa el diseño aprobado; no reemplaza ni cambia unilateralmente los diez pilares o los criterios NEXO. Toda modificación de principios requiere justificación, revisión por el responsable del proyecto, incremento de versión y evaluación de artefactos afectados. Los ADRs conservan decisiones transversales y sus consecuencias. `AGENTS.md` contiene instrucciones operativas y no duplica esta constitución.

**Version**: 1.0.0 | **Ratified**: TODO(RATIFICATION_DATE): pendiente de aprobación del PR | **Last Amended**: 2026-12-26
