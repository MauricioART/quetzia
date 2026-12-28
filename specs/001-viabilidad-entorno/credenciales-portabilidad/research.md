# Matriz de QUETZIA-001-B · Evidencia y decisiones candidatas

**Responsable** MauricioART · **Base** `f1a6e1e1b7712f9a674713a6880df21f314e95d0` · **Fecha** 2026-12-28 (UTC)
**Coordinación** Tarjeta B activa y sin dependencias previas en el [issue #1](https://github.com/MauricioART/quetzia/issues/1). A está aceptada en [PR #59](https://github.com/MauricioART/quetzia/pull/59). La rama de trabajo es `docs/quetzia-001-b-matriz`.

## Custodia y recuperación por plataforma

Se parte de `flutter_secure_storage` 11.2.0 y las implementaciones resueltas en A. Su ciclo de crear, leer, borrar y comprobar ausencia usó un valor sintético. El aislamiento de cuentas, el reinicio y la pérdida de almacén requieren los ensayos de B.

| Sistema | Evidencia y decisión candidata | Pérdida, cambio de cuenta y prueba pendiente |
|---|---|---|
| Windows 11 x64 | A pasó con `flutter_secure_storage_windows 4.2.2`. Su registro Dart usa almacenamiento local protegido con DPAPI. Credential Manager forma parte de la ruta de compatibilidad del plugin. Usar el adaptador del usuario actual y probar un perfil limpio. [Prueba de A](../research.md#t007-en-windows-x64) · [Versión del plugin](https://pub.dev/packages/flutter_secure_storage_windows/versions/4.2.2) · [Microsoft DPAPI](https://learn.microsoft.com/en-us/windows/win32/api/dpapi/nf-dpapi-cryptprotectdata) | Restaurar los datos en la nueva cuenta y volver a configurar las credenciales. Excluir tanto el almacenamiento auxiliar del plugin como las entradas de compatibilidad del backup. MauricioART verifica persistencia tras reinicio, cuenta distinta y almacén no disponible. |
| macOS 15 arm64 | A pasó con `flutter_secure_storage_darwin 0.4.3` en un llavero local efímero, App Sandbox y `usesDataProtectionKeychain: false`. Probar primero el llavero local de una app firmada con el perfil previsto. Keychain Sharing exige validar firma y aprovisionamiento si llega a requerirse. [Prueba de A](../research.md#diagnóstico-de-firma-y-llavero-en-macos) · [Apple TN3137](https://developer.apple.com/documentation/technotes/tn3137-on-mac-keychains) | Ante llavero bloqueado, ofrecer desbloqueo del sistema. Ante cambio o pérdida de llavero, restablecer la vinculación con nuevas credenciales. MauricioART verifica usuario distinto, reinicio, bloqueo y actualización con la firma prevista. |
| Ubuntu 24.04 LTS x64 | A pasó con `flutter_secure_storage_linux 3.0.3`, libsecret y GNOME Keyring en D-Bus de sesión bajo Xvfb. Usar Secret Service cuando la colección esté disponible. [Prueba de A](../research.md#t007-en-escritorios-de-macos-y-ubuntu) · [libsecret](https://gnome.pages.gitlab.gnome.org/libsecret/) · [Secret Service](https://specifications.freedesktop.org/secret-service/latest/) | Con colección bloqueada, ofrecer desbloquear. Si falta servicio, aplicar la degradación de la tabla de modo independiente. En cuenta nueva, crear una vinculación nueva. MauricioART verifica escritorio persistente, sesión D-Bus sin servicio, colección bloqueada y reinicio. |

En los tres destinos, Quetzia debe comprobar el perfil y propósito antes de leer una referencia. El almacén del SO se comparte con otros procesos del usuario según las reglas de la plataforma. Dos perfiles de Quetzia en esa cuenta requieren aislamiento en la app; la separación de cuentas del SO se prueba aparte. Los identificadores visibles de las entradas han de ser opacos y los diagnósticos solo deben conservar estado, fecha y código depurado. Revocar acceso local y revocar una sesión remota son operaciones distintas: el proveedor decide la vigencia remota.

## Intercambio portable y recuperación

| Flujo | Decisión candidata y límite |
|---|---|
| Encargo y dictamen de revisión | Mismo archivo protegido para otra cuenta local o para otro equipo. Firma del emisor y cifrado al destinatario con una biblioteca mantenida. Se verifica la identidad por un canal independiente y se pide confirmación antes de compartir el conjunto mínimo. El origen comprueba autorización, estado, vencimiento y revisión vigente, incluso al confirmar el dictamen. Los reintentos válidos conservan el mismo resultado. |
| Copia completa propia | ZIP con instantánea consistente y manifiesto versionado. Incluir historial, referencias y trabajo reanudable del perfil autorizado. Excluir credenciales de proveedor, claves privadas, cachés y datos de otros perfiles. El manifiesto permite comprobar integridad de archivos. La identidad o procedencia que importe se comprueba con una raíz de confianza independiente. El ZIP base contiene datos personales legibles y debe indicarse antes de guardarlo. |
| Importación curricular | Datos curriculares y recursos autorizados en formato versionado. Una copia completa se restaura en el perfil y biblioteca originales. Si el usuario elige otro perfil, ofrecer la importación curricular cuando proceda. |
| Pérdida del equipo o almacén | Restaurar datos en el destino, volver a vincular el proveedor y verificar nuevas claves de revisión con la contraparte. Suspender encargos todavía abiertos hasta revalidar autorización y vigencia o reasignarlos. Sin la clave privada anterior, los archivos cifrados para ella requieren reemisión por el origen. Preservar decisiones e historial aceptados. |

**Candidatos de protección.** Evaluar libsodium mediante el binding Dart `sodium` como primera opción para la prueba. Las cajas selladas protegen el contenido para el receptor y se requiere una verificación de firma aparte para acreditar al emisor. Validar en cada destino compilación, carga de binarios, licencias del binding y del componente nativo, tamaño y manejo de claves. La selección del formato y de la versión queda pendiente. ZIP de copia e igualdad de hashes no cubren por sí solos las necesidades de un encargo de revisión. Mantener la revisión externa deshabilitada si el adaptador seguro carece de soporte. [Binding Dart](https://pub.dev/packages/sodium) · [Cajas selladas](https://doc.libsodium.org/public-key_cryptography/sealed_boxes) · [Firmas](https://doc.libsodium.org/public-key_cryptography/public-key_signatures) · [Licencia de libsodium](https://github.com/jedisct1/libsodium/blob/master/LICENSE)

### Rutas a verificar

Cada celda identifica un ensayo. En el prototipo, cada dirección verifica una solicitud y un dictamen de referencia cruzada recibidos del origen, además de restaurar una copia sintética en el destino. Los cruces requieren evidencia por sentido. Los resultados observados están en la sección de ejecución.

| Origen → destino | Windows | macOS | Ubuntu |
|---|---|---|---|
| Windows | `WIN-WIN`, distinta cuenta | `WIN-MAC` | `WIN-UBU` |
| macOS | `MAC-WIN` | `MAC-MAC`, distinta cuenta | `MAC-UBU` |
| Ubuntu | `UBU-WIN` | `UBU-MAC` | `UBU-UBU`, distinta cuenta |

## Restauración segura y alcance del ensayo

Secuencia candidata: crear una instantánea SQLite consistente y verificar los archivos antes de publicar la copia. Durante la restauración, validar estructura, versión, alcance, rutas relativas y tamaños antes de extraer en un directorio temporal con acceso restringido. Comprobar integridad, referencias y apertura de la copia migrada. Con autorización de reemplazo, cambiar la referencia activa de forma atómica y conservar la anterior hasta confirmar la nueva. Ante un corte, recuperar la última referencia válida y limpiar los temporales cuando el estado lo permita. [SQLite VACUUM INTO](https://www.sqlite.org/lang_vacuum.html)

**Ensayo B · Windows 11 x64.** Se usó directamente `sqlite3.dll` 3.55.0 del Release de A (SHA-256 `40ac671ffddcaf2e2bc98268e17efe726f7fa49612a4b1e171c8c9a798937750`) con dos tablas sintéticas y WAL activo. `VACUUM INTO` conservó la revisión publicada y el borrador confirmados, incluidos los cambios aún en WAL. Una edición posterior en el origen no alteró la instantánea. `PRAGMA integrity_check` devolvió `ok` y `PRAGMA foreign_key_check` no devolvió filas. El ensayo cubre SQLite en Windows, con el siguiente recorrido descrito en [quickstart.md](quickstart.md). Las rutas cruzadas, el ZIP, las migraciones de producto y el cambio atómico siguen por probar.

## Límites del modo independiente

| Situación | Comportamiento candidato |
|---|---|
| Sin red, proveedor o credencial de proveedor | Abrir, consultar, estudiar y reanudar con los materiales locales y las funciones disponibles. La inferencia, verificación externa y generación que necesiten proveedor quedan indisponibles. |
| Almacén bloqueado o ausente | Informar y ofrecer desbloqueo cuando exista. Con consentimiento explícito, considerar clave propia solo en memoria durante la sesión. Cerrar sesión, cambiar de perfil o terminar la app elimina esa opción. La revisión que exige custodia segura permanece deshabilitada. |
| Sin revisor o sin protección del archivo | Permitir práctica local. Usar una alternativa evaluativa si la política la admite. Si la meta requiere revisión independiente, comunicar la condición y conservar el estado pendiente. |
| Restauración en otro equipo | Trabajar con la biblioteca recuperada y pedir nueva autorización a servicios externos. La restauración conserva evidencia histórica y exige revalidar permisos y encargos abiertos. |

## Próximas decisiones

- **MauricioART** aprobó el ADR 0002. Queda por confirmar la evidencia final de plataforma. La firma de distribución se verifica sobre el artefacto que se vaya a distribuir.
- **MauricioART** confirma versión, dependencias nativas y licencia de la biblioteca de protección tras el ensayo de empaquetado y cruce. Hasta entonces, la decisión permanece propuesta.
- **MauricioART** coordina los casos cruzados y de recuperación. Los paquetes responsables de los adaptadores, revisión y restauración reciben estas verificaciones como entrada de implementación.

## Ejecución de las pruebas de B

MauricioART aprobó el ADR 0002. La aceptación cubre el enfoque de custodia, separación de artefactos y recuperación. El binding de producto, el contrato de archivos y los resultados de la aplicación Flutter precisan verificación por separado.

**Prototipo.** La rama local `ci/quetzia-001-b-verification` (`da9e4ad`) contiene el ensayo independiente, con PyNaCl 1.6.2 como binding de prueba a libsodium. Las identidades son vectores sintéticos públicos del ensayo. El resultado acredita el uso de las operaciones de la biblioteca y la lectura de los artefactos de prueba. La habilitación de un formato de producto y de su binding de Dart sigue pendiente.

| Caso | Resultado en Windows 11 x64, build 26300 | Límite |
|---|---|---|
| T003, custodia | DPAPI `CurrentUser` protegió un valor sintético y otro proceso de PowerShell lo recuperó bajo el mismo usuario. | La sesión tiene un token estándar. Falta ejecutar como otra cuenta del SO para acreditar el aislamiento. La prueba tampoco ejerce la separación entre perfiles dentro de Quetzia. |
| T005, `WIN-WIN` | PyNaCl 1.6.2 verificó solicitud y dictamen sintéticos. Rechazó destinatario distinto, alteración, firma de otro emisor, vencimiento y revocación simulada. La segunda importación dejó un solo recibo en SQLite. | Ensayo de biblioteca y prototipo, con dos identidades sintéticas en una cuenta del SO. |
| T007, `WIN-WIN` | SQLite 3.50.4 de Python restauró el borrador y el historial. Rechazó perfil ajeno, versión futura, ruta ajena al conjunto permitido y hash inválido. Dos procesos terminaron antes y después del cambio de referencia. El reinicio leyó la referencia esperada, conservó la biblioteca previa y dejó el encargo abierto por revalidar y el proveedor sin autorización. | Ensayo local de archivos y SQLite. T006 conserva su prueba separada con SQLite 3.55.0 del binario de A. |

Comandos de verificación local, desde el directorio del prototipo y con su entorno temporal de Python:

```text
python -m pip install --only-binary=:all: PyNaCl==1.6.2
python portable.py prepare windows fixtures
python portable.py verify windows fixtures --origins windows
```

### Bloqueos de entorno

- **Windows 11 x64.** Se confirmó que la identidad de ejecución carece de privilegios administrativos incluso fuera del sandbox. MauricioART debe habilitar una segunda cuenta de prueba con una sesión separada para comprobar separación real del SO. Los perfiles de aplicación deben verificarse cuando exista el adaptador de Quetzia.
- **macOS 15 arm64 y Ubuntu 24.04 x64.** La prueba específica de B está preparada en la rama de verificación. La publicación de la rama y su ejecución en runners están pendientes de autorización. La autorización anterior para la rama de la tarjeta A cubría las pruebas de A.
