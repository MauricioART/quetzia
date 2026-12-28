# ADR 0002 · Custodia local y artefactos portables

**Estado** Aceptado por MauricioART · **Fecha** 2026-12-28 (UTC) · **Responsable** MauricioART · **Origen** [QUETZIA-001-B](https://github.com/MauricioART/quetzia/issues/1)

## Contexto

La tarjeta A acreditó operaciones básicas de credenciales, archivos y SQLite en los tres destinos. La plataforma de origen protege el secreto con sus propias reglas. Los datos que necesitan moverse entre sistemas requieren un formato independiente del almacén local.

## Decisión

- Custodiar secretos por cuenta del sistema y resolver referencias por perfil y propósito a través del adaptador. Recrear vínculos y autorizaciones en el destino.
- Ofrecer una copia propia de la biblioteca con instantánea verificable. Para compartir un curso o tramitar una revisión, usar la operación y el formato de su alcance.
- Usar firma y cifrado al destinatario mediante una biblioteca mantenida para el encargo de revisión. Mantener las claves privadas en custodia local y proteger los temporales. Mantener disponibles las funciones de estudio local si falla el adaptador o falta un servicio.
- Restaurar mediante preparación y validación previa al cambio de biblioteca activa. Preservar la anterior hasta confirmar apertura y recuperar la última referencia válida tras un corte.

## Alternativas evaluadas

- Un almacén en el directorio de la biblioteca facilitaría copiar secretos entre sistemas y ampliaría el acceso a quien reciba una copia de datos. Se prefiere la custodia nativa con nueva vinculación en el destino.
- Un formato de copia único para todos los flujos llevaría el historial personal al intercambio de revisión. Se prefieren artefactos separados con el alcance explícito.
- El intercambio protegido con libsodium es candidato por el soporte de sellado y firmas. La selección depende de comprobar el binding, la licencia y el empaquetado en los tres destinos.

## Validación

Probar las seis rutas entre sistemas y las tres rutas locales, además de la recuperación tras interrupción y pérdida de credencial. Registrar autorización, alcance y resultado con datos sintéticos en la matriz de B.

## Consecuencias

El producto debe distinguir estados de custodia indisponible, pérdida de credencial y operación de recuperación. La aceptación de interoperabilidad exige ensayos entre las tres plataformas y el artefacto de macOS con la firma prevista. La [matriz de B](../../specs/001-viabilidad-entorno/credenciales-portabilidad/research.md) identifica evidencia y pendientes.
