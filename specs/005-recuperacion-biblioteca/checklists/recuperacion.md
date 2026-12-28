# Revisión de requisitos de recuperación · QUETZIA-003-C

**Objetivo** Revisar integridad, privacidad y alcance de la [especificación](../spec.md) y su [contrato](../contracts/apertura.md).
**Fecha** 2026-12-28. Lista de Spec Kit para el revisor. Cada marca indica aprobación de calidad del requisito, independiente de la implementación.

## Integridad

- [ ] CHK001 ¿FR-001 distingue la versión efectiva incluida en WAL y la versión de selector de FR-004?
- [ ] CHK002 ¿FR-002 y SC-001 precisan qué ocurre con una copia incompleta y con una verificada?
- [ ] CHK003 ¿El modelo delimita sin ambigüedad qué estado conserva cada corte de SC-001?
- [ ] CHK004 ¿FR-003 y FR-005 cubren la incertidumbre tras confirmar y la ausencia del original?
- [ ] CHK005 ¿FR-004 identifica el trabajo de QZ-12 que debe conservarse al reabrir dos veces?

## Acceso y diagnóstico

- [ ] CHK006 ¿El contrato de FR-005 define una acción segura para cada error y para un motivo desconocido?
- [ ] CHK007 ¿FR-006 delimita qué información recibe el llamador autorizado y cuál se excluye del mensaje?
- [ ] CHK008 ¿FR-007 y SC-004 distinguen al propietario activo de la apertura que falló?

## Notas

Las marcas pertenecen al revisor. La implementación solo consulta el estado de la lista.
