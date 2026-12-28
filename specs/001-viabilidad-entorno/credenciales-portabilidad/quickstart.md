# Verificación de QUETZIA-001-B

Usar [los entornos de A](../quickstart.md), perfiles y cuentas de prueba, y materiales sintéticos. Registrar revisión, SO y arquitectura, versión de adaptadores, comando, resultado y alcance. Un caso sin entorno o prototipo se registra como pendiente, con motivo y responsable.

## Custodia y modo independiente

1. En una cuenta del SO nueva, crear dos perfiles de Quetzia. Guardar un valor sintético para el primero, cerrar la app y volver a abrirla. Comprobar lectura en el primer perfil, ausencia de acceso mediante el segundo perfil y otra cuenta del SO, y borrado en el perfil original.
2. Repetir con almacén bloqueado o no disponible según la [matriz](research.md#custodia-y-recuperación-por-plataforma). Comprobar el diagnóstico y, si existe en el prototipo, el uso temporal con consentimiento y su retirada al cambiar de perfil o cerrar la app.
3. Con la red deshabilitada y sin credenciales, abrir y retomar un intento sintético. La UI debe reflejar qué acciones requieren proveedor o revisión independiente. Comprobar que no se simule la validación.

## Intercambio de revisión

1. Crear un encargo y un dictamen sintéticos. Verificar identidades por un canal separado. Transferir ambos archivos con el selector en cada dirección de la [matriz](research.md#rutas-a-verificar). El destino recibe el mínimo autorizado.
2. Presentar una entrada alterada, una destinada a otra identidad y un encargo revocado, vencido o reemplazado. Comprobar error y ausencia de cambios en la biblioteca. Reimportar el dictamen válido y comprobar que el resultado previo se conserva una sola vez.
3. Simular pérdida del almacén de una cuenta de prueba. Comprobar que la práctica local continúa y que emitir nuevamente el encargo requiere vincular y verificar la credencial nueva.

## Instantánea SQLite y restauración

Para el ensayo de instantánea, ejecutar en una base nueva con SQLite 3.55.0. Usar `original.db` y un destino inexistente, `snapshot.db`. En Windows se usó la DLL identificada en [research.md](research.md#restauración-segura-y-alcance-del-ensayo) a través de su API SQLite estándar.

```sql
PRAGMA journal_mode=WAL;
PRAGMA foreign_keys=ON;
CREATE TABLE revision(id INTEGER PRIMARY KEY, content TEXT);
CREATE TABLE draft(
  id INTEGER PRIMARY KEY,
  revision_id INTEGER REFERENCES revision(id),
  content TEXT
);
BEGIN;
INSERT INTO revision VALUES (1, 'synthetic revision');
INSERT INTO draft VALUES (1, 1, 'synthetic draft');
COMMIT;
VACUUM INTO 'snapshot.db';
UPDATE draft SET content = 'later modification' WHERE id = 1;
```

Abrir `snapshot.db` en otra conexión. `PRAGMA integrity_check` debe devolver `ok`, `PRAGMA foreign_key_check` debe devolver cero filas y la consulta de `draft` debe seguir mostrando `synthetic draft`. Comprobar que el borrador de origen muestra `later modification`.

Cuando exista un prototipo de copia y restauración, empaquetar una biblioteca con historial y borrador sintéticos. Revisar el ZIP y confirmar que excluye las credenciales y datos de otros perfiles. Restaurarla en instalación limpia y verificar identidad, estado y referencias. Repetir con entrada inválida, destino de otro perfil, y una interrupción a cada lado del cambio de referencia activa. En cada caso comprobar que el sistema abre una biblioteca íntegra, conserva la anterior mientras corresponda y exige validar de nuevo las autorizaciones pendientes.
