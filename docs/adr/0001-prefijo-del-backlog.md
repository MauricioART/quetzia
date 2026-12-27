# ADR 0001 · Prefijo de los identificadores del backlog

Los paquetes y tarjetas usan `QUETZIA-` con la numeración y los sufijos existentes. Por ejemplo, `QUETZIA-001-A` pertenece al [issue #1](https://github.com/MauricioART/quetzia/issues/1).

El número de issue y su URL son las referencias permanentes. Los títulos, las listas de tarjetas y las dependencias muestran el identificador actualizado. Los scripts reconocen el nuevo prefijo y la caché local se regenera mediante `python scripts/sync_issues.py`.
