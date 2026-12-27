# Desarrollo de Quetzia con Spec Kit y Codex

## Preparación
- Spec Kit **1.5.1**, integración Codex, scripts Python, extensión integrada Bug Triage **1.0.2**. Se generaron con `specify init --here --force --non-interactive --integration codex --script py --extension bug` sobre una línea base revisable. Los archivos generados permanecen intactos; la constitución es propia de Quetzia. Licencia de los archivos upstream: [MIT](third-party/spec-kit-LICENSE.txt).
- Instala el ejecutable local con `uv tool install specify-cli==1.5.1`, verifica `specify version` y `specify integration status`. No vuelvas a ejecutar init sobre este checkout.
- Inicia sesión en Codex con tu cuenta ChatGPT y marca el repositorio como confiable solo tras revisar la configuración. No guardes API keys ni tokens en el repo. Este proyecto no necesita una API key para usar Codex con la suscripción.
- Ejecuta `python scripts/validate.py`. En Windows, usa `py -3` si `python` no está en PATH. Revisa `/status` o la barra de estado; `/compact` permite compactación manual.

## Fuente de verdad
| Información | Ubicación |
|---|---|
| Roadmap, paquetes y dependencias | Issues/milestones QUETZIA existentes |
| Principios | `.specify/memory/constitution.md` |
| Requisitos acordados y pruebas de aceptación | `specs/<feature>/spec.md` |
| Diseño de la funcionalidad | `plan.md`, artefactos de diseño necesarios |
| Estado de implementación | `tasks.md` (IDs de tarjeta QUETZIA trazables) |
| Decisiones transversales | `docs/adr/` |
| Evidencias de ejecución | PR y, cuando necesario, quickstart/informe de prueba |

El issue representa el paquete, no cada tarea interna. Evita crear otros issues por cada tarea T001. Conserva la referencia a la tarjeta QUETZIA correspondiente. El diseño QUETZIA referido por los issues no está versionado en el repositorio actual; solicita al propietario las referencias autorizadas para el paquete antes de resolver su diseño. No publiques archivos privados por defecto.

## Ciclo recomendado
1. Usar `$issue-context` para recuperar el paquete, comprobar dependencias y coordinar responsable en GitHub (ver sección siguiente).
2. Crear una rama revisable, por ejemplo `git switch -c feat/nexo-001-viabilidad`. Spec Kit core no crea ramas automáticamente; no instalamos una extensión Git que añada hooks automáticos.
3. En el chat de Codex, invocar las skills por separado:
   - `$speckit-specify`: issue/card, criterios, documentos aprobados y alcance.
   - `$speckit-clarify` para interrogantes relevantes.
   - `$speckit-plan`: investigar versiones y diseñar, respetando constitución; revisar antes de continuar.
   - `$speckit-checklist` según riesgos y `$speckit-tasks` con pruebas explícitas y referencias QUETZIA.
   - `$speckit-analyze` antes de escribir código.
   - `$speckit-implement` para una fase/tarjeta delimitada; registrar evidencia y pendientes.
   - `$speckit-converge` antes de entregar el paquete: corregir brechas y repetir; no sustituye pruebas ni revisión.
4. Ejecutar la validación real de producto cuando exista, comparar el diff y realizar revisión independiente (por ejemplo `codex review --base main` si disponible). Abrir PR con evidencia y sin cerrar el issue si sigue incompleto.
5. Integrar luego de CI y aprobación del responsable. No desactivar verificaciones.

Ejemplo de primera invocación:
```text
$speckit-specify
Paquete QUETZIA-001 (#1), tarjeta A.
Define los entregables y verificaciones del inventario de SDK, hosts y conectores.
Usa los criterios del issue y documentos QUETZIA aprobados disponibles.
No presupongas compatibilidad, credenciales ni resultados de compilación.
Identifica las referencias faltantes y decisiones que necesita aprobar el responsable.
```

Para defectos: `$speckit-bug-assess`, `$speckit-bug-fix`, `$speckit-bug-test`, vinculando el issue y usando datos sintéticos. Para cambios pequeños y mecánicos, prompt directo, verificación y PR. El workflow oficial `speckit` está instalado; utilizar manualmente las skills hasta validar el proceso; el workflow no reemplaza los gates adicionales ni el CI.

## Contexto de issues (CLI-first)
- GitHub CLI autenticado: `python scripts/sync_issues.py` descarga todos los issues paginados sin volcar sus cuerpos al contexto. Solo almacena paquetes QUETZIA, excluye PR y conserva cuerpos, hashes, fechas, asignaciones y dependencias declaradas. Si no hay CLI autorizado, consulta el issue puntual mediante el conector o importa una exportación REST completa y recién obtenida con `python scripts/sync_issues.py --input export.json`. El import registra cuándo se importó, no garantiza la actualidad de la exportación.
- La proyección JSON se reemplaza atómicamente en `.cache/github/snapshot.json`, ignorada por Git. Si falla la sincronización conserva la última copia. Cada sesión/worktree mantiene su propia caché; nunca contiene credenciales ni se comparte como mecanismo de coordinación. No hace falta introducir los 54 cuerpos en el contexto del modelo.
- `python scripts/issue_context.py QUETZIA-001` devuelve un único cuerpo y el estado de dependencias, sin cuerpos de dependencias. `--index` devuelve únicamente campos resumen. La copia vence a las 24 horas por defecto; `--allow-stale` solo sirve para lectura offline. Un estado desconocido nunca equivale a listo. Las dependencias provienen de la sección Markdown del issue, no de un grafo de bloqueos GitHub.
- Al iniciar sesión, antes de reclamar trabajo, antes de abrir PR y antes de cerrar, confirma estado y dependencias relevantes en GitHub, revisa comentarios y asignación; no actúes usando solo la copia. Asigna responsable A/B si ambas sesiones usan la misma identidad. Acuerda en qué tarjeta y rama trabaja cada una; no existe bloqueo atómico por comentario. Usa Git/CLI para búsquedas, diffs, logs y pruebas locales; MCP cuando aporte acceso o funcionalidad. Evita imprimir grandes resultados.

## Dos sesiones/agentes y contexto
- Usa una rama/worktree por paquete o incremento independiente. No edites el mismo `tasks.md`/contrato desde dos ramas sin coordinación. Valida dependencias y límites de archivos antes de paralelizar. Los artefactos y PR son la transferencia de contexto, no la conversación completa.
- Spec Kit utiliza `.specify/feature.json` local; no se versiona. Cambiar de rama no selecciona necesariamente la funcionalidad. Verifica el destino antes de cada skill; en una sesión puedes fijar `SPECIFY_FEATURE_DIRECTORY` a `specs/<feature>` según la documentación. Elimina el override al cambiar de tarea.
- Codex utiliza un presupuesto operativo de 250K y compactación a 150K en la configuración del repo; no es una garantía estricta del consumo de suscripción. Mantén esfuerzo medium cotidiano, high solo para decisiones complejas y elige modelos más ligeros cuando convenga. Usa búsquedas selectivas y resumen de errores; conserva los requisitos y estado en el repo.
- Nunca compartas credenciales de cuentas ChatGPT, GitHub o proveedores. Usa permisos individuales y revisión por PR.

## CI y controles GitHub
La comprobación **Governance / validate** valida el scaffolding y hace un smoke test del flujo de archivos, sin invocar IA, acceder a secretos ni probar una aplicación no existente. QUETZIA-001 define SDK y plataformas; QUETZIA-002 agrega formato, análisis, pruebas Dart y paridad VM/Chrome, y las tareas de plataforma agregan Flutter y matriz de hosts. No se considerarán esas pruebas implementadas hasta que existan y se ejecuten.

Tras confirmar que el check funciona en GitHub Actions, configurar un ruleset para `main`: exigir PR, check de validación, bloquear force push y eliminación, resolver conversaciones. Si hay revisor independiente disponible, exigir aprobación y descartar aprobaciones obsoletas; no bloquear a un único mantenedor sin una ruta válida de revisión. Habilitar secret scanning/push protection y alertas si están disponibles. Dependabot para Actions ya queda configurado; agregar ecosistemas Dart/pub cuando haya manifiestos y compatibilidad comprobada. No hay despliegue automático.

## Actualización controlada
Actualizar Spec Kit en una rama dedicada, fijar la versión, revisar cambios/permissions/skills y repetir las pruebas. No instalar extensiones, MCP ni hooks de terceros sin justificación y revisión. Prioriza GitHub CLI y el conector GitHub existente; no dupliques estas capacidades en skills personalizadas. Evalúa las skills nuevas con tareas repetibles y mide retrabajo, duración y consumo de cuota.

Documentación: [Spec Kit](https://github.github.com/spec-kit/) · [Codex](https://developers.openai.com/codex/config-reference/) · [GitHub Actions](https://docs.github.com/actions).
