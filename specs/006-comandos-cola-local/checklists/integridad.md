# Revisión de integridad · QUETZIA-004-A

**Fecha** 2026-12-28 · [Especificación](../spec.md) · [Plan](../plan.md) · Preguntas para la revisión humana previa a implementar

## Identidad y privacidad

- [ ] CHK001 ¿FR-001 y el contrato definen quién revalida permisos y pertenencia antes de recuperar cualquier resultado, incluido un intento ajeno?
- [ ] CHK002 ¿FR-002 distingue sin ambigüedad la identidad compartida de los campos comparados, incluso entre los dos tipos de operación?
- [ ] CHK003 ¿La representación de políticas preserva la igualdad de origen de v2, el orden del lote y la diferencia entre versión ausente y explícita? [FR-002, modelo]
- [ ] CHK004 ¿SC-001 permite reconocer el resultado histórico completo sin duplicar la referencia privada ni resolver otra vez la política? [FR-003]

## Fallos y entrega

- [ ] CHK005 ¿FR-004 y el contrato distinguen rechazo, cancelación tardía, reversión comprobada y confirmación incierta?
- [ ] CHK006 ¿SC-003 define cuántos efectos, recibos y eventos deben observarse a ambos lados de la confirmación para cada corte?
- [ ] CHK007 ¿FR-005 separa la lectura por posición del estado por consumidor y conserva la información causal que necesitará B?
- [ ] CHK008 ¿SC-004 y el modelo cubren ambos orígenes, una versión futura en WAL y el tratamiento de un recibo ilegible sin inferir historial?

## Notas

Registrar los cambios solicitados en los artefactos correspondientes. La revisión de la propuesta y la evidencia de ejecución tienen momentos distintos.
