# Revisión de requisitos de recuperación y acceso · QUETZIA-005-A

**Fecha** 2026-12-29 · Para revisión del [plan](../plan.md), la [especificación](../spec.md) y el [contrato](../contracts/perfiles.md).

## Integridad del alta

- [ ] CHK001 ¿FR-001 y FR-003 distinguen el nombre visible, la identidad de perfil y la identidad de una petición repetida?
- [ ] CHK002 ¿US1 distingue la biblioteca vacía elegida de una instalación solicitada pero fallida?
- [ ] CHK003 ¿FR-004 y el modelo indican a partir de qué momento un alta es visible y qué ocurre si se pierde la respuesta?
- [ ] CHK004 ¿SC-003 permite juzgar cada combinación de preparación y destino, incluido un fallo del lector tras confirmar?

## Autorización y ciclo de vida

- [ ] CHK005 ¿FR-005 define qué validar antes de entrar en un par recordado y qué se conserva si falla la apertura?
- [ ] CHK006 ¿FR-006 y SC-005 distinguen la competencia por el registro de la competencia por una biblioteca activa?
- [ ] CHK007 ¿FR-007 precisa qué pueden revelar una denegación y un diagnóstico en una cuenta con varios perfiles?
- [ ] CHK008 ¿El plan delimita la entrega a B y separa las pruebas sintéticas de la aceptación en los tres sistemas de escritorio?
