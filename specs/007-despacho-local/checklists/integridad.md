# Revisión de integridad · QUETZIA-004-B

**Fecha** 2026-12-28 · [Especificación](../spec.md) · [Contrato](../contracts/despacho.md) · [Modelo](../data-model.md)

## Identidad y confirmación

- [ ] CHK001 ¿FR-001 y FR-002 definen de forma inequívoca qué se comparte entre dos consumidores y qué debe ocurrir una vez por cada uno?
- [ ] CHK002 ¿El contrato de US1 distingue una operación local, una llamada a otro propietario y la pérdida de su respuesta?
- [ ] CHK003 ¿SC-002 permite distinguir recuperación de un resultado previo, conflicto y confirmación incierta?
- [ ] CHK004 ¿El modelo conserva una espera sin confirmar el efecto y evita que una respuesta tardía sobrescriba una entrega completada?

## Avance y recuperación

- [ ] CHK005 ¿FR-004 identifica la entidad, revisión y consumidor necesarios para resolver una dependencia, incluso si hay varios tipos de evento?
- [ ] CHK006 ¿SC-003 demuestra progreso con una página ocupada, un ciclo y una predecesora que llega después del reinicio?
- [ ] CHK007 ¿FR-005 y FR-006 definen el tratamiento de versiones desconocidas antes de interpretar referencias y de permisos retirados durante la entrega?
- [ ] CHK008 ¿SC-005 exige preservar recibos, secuencias, eventos e historial de cada origen admitido y rechazar una versión futura?

Las marcas corresponden al revisor de los requisitos. La evidencia de ejecución se registra por separado.
