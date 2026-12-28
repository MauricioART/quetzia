# Contrato propuesto de puertos locales · QUETZIA-002-A

La [especificación](../spec.md) define la aceptación y el [modelo de valores](../data-model.md) define los campos. El contrato ejecutable será la API Dart de las dos bibliotecas.

| Superficie | Entrada | Salida |
| --- | --- | --- |
| Lectura | Solicitud tipada y contexto de consulta | Resultado de una vista con procedencia y, si aplica, página. El consumidor conserva alcance y revisión al paginar. |
| Comando durable | Solicitud tipada y metadatos de creación o actualización | Resultado tipado. La variante de actualización lleva la revisión esperada. |
| Reloj | Invocación del consumidor | Instante UTC. Las pruebas pueden suministrar un reloj fijo. |
| Comparación exacta | Numerador escalado, denominador y umbral escalado | Resultado booleano. Un denominador inválido produce un error de entrada. |

El propietario del futuro comando comprueba autorización antes de recuperar un resultado previo. Un reintento autorizado con la misma identidad y carga devuelve el resultado guardado. Una carga distinta con la misma identidad informa `IDEMPOTENCY_CONFLICT`. Una operación nueva con revisión esperada antigua informa `REVISION_CONFLICT`. La implementación transaccional y sus pruebas pertenecen a QUETZIA-004.

Los consumidores pueden ramificar mediante códigos estables para errores de entrada, referencia, permiso, estado, contexto, política, revisión, idempotencia, proveedor, almacenamiento o cancelación. Cada propietario introduce sus códigos específicos al implementar su contrato. Mensajes y detalles de prueba usan datos sintéticos.

Esta tarjeta inicia la superficie pública. Una evolución que cambie el significado o la compatibilidad de un valor requiere revisión con sus consumidores y la decisión de versionado correspondiente.
