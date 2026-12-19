## v1.0.10 - Estabilidad, seguridad y cierre de auditoría

### Correcciones críticas
- **Persistencia de formularios**: los campos de alta ya no pierden el texto al reconstruirse la pantalla; los controllers y scroll se crean una sola vez y se liberan correctamente.
- **Carga inicial**: preferencias y cierre actual se cargan en orden, evitando carreras y estados incompletos. Se agregaron guardas `mounted` en todos los flujos asíncronos.
- **Base de datos v15**: índice único de facturas por `cierre_id` y número, y `PRAGMA foreign_keys = ON` para integridad referencial.
- **Sesiones abiertas vacías**: el cierre elimina únicamente sesiones abiertas sin documentos; nunca borra sesiones con datos.
- **Cierre y edición transaccionales**: el cierre de sesión y el guardado de correcciones se ejecutan en una sola transacción. Cada edición, alta o baja de documento registra su corrección de auditoría en la misma operación.
- **Transferencias**: se unificó el número en la columna `numero`, tanto al crear como al editar, incluyendo registros antiguos.
- **Historial**: se refresca automáticamente al volver de editar un cierre.
- **Totales de tarjetas**: PDF y ticket térmico usan la misma fuente de cálculo, incluyendo tarjetas individuales cuando existen.
- **RUT, hora y fechas**: validación de RUT con número positivo, hora `HH:mm`, montos mayores a cero y rango de fechas en el historial.
- **Apertura de caja**: se eliminó el valor fijo de `150000`; el ticket de entrega usa la apertura real y nunca imprime un negativo.
- **Documentos vacíos**: no se generan ni encolan tickets de contado/crédito sin facturas del tipo correspondiente.
- **Configuración**: los cambios se aplican solo al presionar Guardar; Cerrar descarta todo. La impresora elegida se guarda en la base de datos y la carga de impresoras espera a la configuración.
- **Impresión**: se comprueba el resultado real de imprimir; cancelar ya no muestra un éxito falso.
- **Mensajes de Drive/PDF**: se corrigieron los avisos de éxito cuando no se guardó ninguna ruta o la subida fue parcial.

### Seguridad
- **Credenciales de Google Drive**: `client_secret`, `access_token` y `refresh_token` se guardan cifrados con `flutter_secure_storage` (Windows Credential Manager/DPAPI). Las columnas SQLite quedan vacías y los valores antiguos se migran automáticamente.
- **Logs sin datos sensibles**: se sanitizan mensajes, errores, stack traces, acciones de usuario y eventos de sesión. Se dejaron de registrar RUT, montos, nombres de cajero, rutas, nombres de archivo y enlaces de Drive.
- **Actualizador endurecido**: exige asset de Windows y digest SHA-256, valida rutas del ZIP contra zip-slip, descarga en streaming sin cargar todo en memoria y respalda el contenido completo antes de reemplazarlo, con rollback si falla.
- **Actualizaciones**: la versión actual se obtiene de `package_info_plus`, un release sin asset ya no se reporta como “al día” y los errores de red se muestran al usuario.

### PDF y documentos
- **Paginación automática**: el resumen y los listados usan `MultiPage`, evitando contenido cortado cuando hay muchas filas.
- **Unicode**: fuente DejaVuSans embebida para acentos, ñ y caracteres especiales.
- **Nombres únicos**: los archivos usan fecha, sesión y timestamp, y los segmentos de carpeta se sanitizan para evitar caracteres inválidos o rutas fuera del directorio base.
- **Guardado independiente**: un fallo en la ruta de servidor ya no oculta ni revierte el guardado local.
- **Fecha y hora**: el encabezado del PDF incluye fecha y hora del cierre.
- **Resumen de Don José**: se separan correctamente boletas y facturas guardadas como `Boleta 123` / `Factura 123`.

### UI/UX y accesibilidad
- **Enter y tabulación**: Enter agrega/guarda cuando los campos obligatorios están completos, tanto en formularios como en diálogos de edición y alta; después de agregar, el foco vuelve al primer campo.
- **Validaciones visibles**: se muestran errores cuando falta un dato, el monto es cero, el RUT/hora es inválido o falta el motivo en “Otros”.
- **RUT vacío**: al limpiar el RUT de una boleta o pago se guarda vacío, sin conservar el valor anterior ni mostrar `N/A`.
- **Accesibilidad**: botones con área mínima de 48×48 dp y tooltip, textos explícitos de al menos 14 px y encabezados/secciones con `Semantics`.
- **Configuración de impresión**: selector integrado, opción de impresora por defecto y checkbox de “Facturas Mixtas”.
- **Don José**: conserva el tipo Boleta/Factura aunque el número quede vacío.
- **Facturas mixtas**: distinción correcta en listados y documentos.
- **Reloj**: la hora mostrada se actualiza de forma consistente.

### Refactor y mantenimiento
- **Pantallas modulares**: `cierre_diario_screen.dart` y `editar_cierre_screen.dart` se dividieron en archivos por responsabilidad; la impresión térmica se separó en `thermal_print_tickets.dart`.
- **Código compartido**: widgets de listas/formularios, formateadores de entrada, validaciones, totales de cierre y formato de moneda centralizados.
- **Dependencias**: se eliminaron `provider`, `cupertino_icons` y los `dependency_overrides`; se migró a `material_ui`, `cupertino_ui`, `package_info_plus` y `flutter_secure_storage`.
- **Inicialización**: `main.dart` captura fallos de logger/DB/FFI y muestra una pantalla de error controlada en lugar de abortar.
- **Windows**: instancia única mediante mutex, metadatos del ejecutable actualizados y script de release con subida automática de versión y compatibilidad con Windows.

### Pruebas
- Se agregó cobertura para validaciones de RUT/hora, totales de cierre, updater (versiones, assets, zip-slip y hash), logger (sanitización y no bloqueo), base de datos y escape de consultas de Google Drive.
- `flutter analyze` sin issues y `flutter test` con 17 pruebas en verde.
