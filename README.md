# Quetzia

Proyecto de aprendizaje adaptativo con backlog NEXO. Este repositorio está en la fase inicial de configuración de ingeniería; la implementación y la selección reproducible de SDK se desarrollarán por paquetes.

- [Backlog NEXO](https://github.com/MauricioART/quetzia/issues)
- [Constitución de ingeniería](.specify/memory/constitution.md)
- [Instrucciones para Codex](AGENTS.md)
- [Guía de desarrollo y Spec Kit](docs/development.md)

## Empezar

Requisitos de este entorno de desarrollo: Git, Python 3.11+, Codex CLI y, opcionalmente, uv para la CLI de Spec Kit. Las skills y scripts oficiales de Spec Kit ya están versionados; no es necesario reinicializar el repositorio.

```sh
uv tool install specify-cli==1.5.1
specify version
specify integration status
python scripts/validate.py
codex
```

Empieza por [NEXO-001](https://github.com/MauricioART/quetzia/issues/1), siempre que el responsable del proyecto apruebe su alcance. Para detalles, consulta la guía.
