# Investigación · QUETZIA-002-A

## SDK y pruebas

**Decisión propuesta**. Usar Dart 3.14.4 y `test` 1.32.0 como candidato de desarrollo. Resolver dependencias y guardar el lockfile de la suite. Usar las mismas pruebas en VM y Chrome.

**Motivo**. QUETZIA-001-A documenta ese SDK en los tres entornos de viabilidad. En esta sesión se observó Dart 3.14.4 estable en Windows x64 y Chrome 159.0.8154.113 instalado. La caché contiene el candidato `test` 1.32.0 con requisito de SDK compatible. La resolución y el arranque de las pruebas son comprobaciones de implementación.

**Alternativas**. Una prueba dependiente de Flutter introduciría un requisito de plataforma en el entorno de pruebas del núcleo. Mantener suites separadas haría más difícil evidenciar que ambas ejecuciones cubren los mismos casos.

## Contratos y puertos

**Decisión propuesta**. Exponer valores comunes en el paquete de contratos y puertos distintos en el núcleo. Los tipos Dart compartidos constituirán el contrato ejecutable. Usar pruebas que importen ambas bibliotecas como consumidor.

**Motivo**. Diseño técnico, Interacciones §2 y KM-023 establecen llamadas directas tipadas, alcance explícito y metadatos durables diferenciados. Las variantes de metadatos permiten exigir revisión esperada en cada actualización y mantener su ausencia en una creación.

**Alternativas**. Un solo objeto de metadatos para lectura y escritura mezclaría condiciones diferentes. Un esquema de transporte generaría una segunda representación para una llamada local.

## Comparación exacta y verificación posterior

**Decisión propuesta**. Exponer una comparación inclusiva de fracción y umbral en millonésimas, usando `BigInt` antes del producto y un resultado explícito para denominador inválido.

**Motivo**. Mastery §5 define una escala de un millón y comparación sobre valores exactos. Crear el primitivo en A permite a B verificar operaciones que lo consumen. La selección, el desempate y los cálculos de dominio se comprueban con los casos de sus paquetes.

**Alternativas**. Convertir la medición a punto flotante o redondear antes de comparar puede cambiar la decisión en el límite. La suite de A verifica casos adyacentes, igualdad y un producto fuera del rango exacto de un entero JavaScript.

## Límite de dependencias

**Decisión propuesta**. Mantener los paquetes de producción sin dependencias externas y usar el paquete de pruebas solo para desarrollo. Revisar los imports y exports de producción de A y dejar el control del árbol transitivo integrado para B.

**Motivo**. El listado de dependencias de paquetes y las importaciones del SDK ofrecen evidencias complementarias. Una dependencia del ejecutor de pruebas pertenece a un cierre diferente del código que se distribuye.
