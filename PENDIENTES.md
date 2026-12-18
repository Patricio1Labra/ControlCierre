# Pendientes — ControlCierre

Backlog consolidado y priorizado de la auditoría.

- Puntos 1–16: corregidos (14 y 15 parciales; ver residuales en P1).
- Puntos 17–25: pendientes originales.
- Puntos 26–50: hallazgos nuevos de la auditoría actual.

> Referencias `archivo:línea` aproximadas; verificar al abordar cada ítem.

## P0 — Crítico (crashes, pérdida de datos, integridad)

- [x] **17. Controllers creados en cada `build()` borran lo escrito y hacen leak.**
  Los `_buildFormulario*` de `lib/screens/cierre_diario_screen.dart:677,886,1012,1138,1240,1393,1475,1614,1737`
  instancian `TextEditingController` en `build`; cualquier `setState` recrea los
  campos y pierde el texto digitado. Controllers de diálogos
  (`408,3209,3790-3799`) y `ScrollController` (`1912`) nunca se disponen.

- [x] **23. Auditoría no transaccional.**
  Los cambios de documentos se escriben directo a DB, pero las correcciones solo
  al pulsar Guardar (`editar_cierre_screen.dart:219,247,1092`); salir sin guardar
  deja datos modificados sin trazabilidad. Tras un primer guardado, las
  comparaciones siguen contra `widget.cierre` original (`1068`), registrando
  "antes" incorrecto. Vaciar un RUT conserva el anterior (`322`).

- [x] **26. Deadlock del logger si se loguea antes de `initialize()`.**
  `_writeLog` encola `_appendLog` en `_writeQueue`; `_appendLog` llama
  `initialize()` si `_currentLogFile == null`, y `initialize()` termina con
  `await info('Logger', ...)`, que vuelve a encolar en la misma cola que está
  esperando (`lib/services/logger_service.dart`). Se cuelga si se loguea antes de
  inicializar o si falla la inicialización. Fix: `initialize()` no debe loguear
  internamente, o `_appendLog` debe inicializar sin pasar por la cola.

- [x] **27. Contexto usado después de `pop()` en Configuración.**
  En `lib/screens/cierre_diario_screen.dart` (botón “Buscar actualizaciones”,
  ~3400) hace `Navigator.pop(context); await showManualUpdateDialog(context);`
  con el contexto ya desactivado del diálogo. Capturar el contexto padre o
  mostrar el diálogo después del pop con un contexto vigente.

- [x] **28. `getConfiguracionImpresion` devuelve `id == null` si la tabla está vacía.**
  `lib/services/database_service.dart:846-863` inserta el default pero devuelve el
  objeto local sin id; luego `updateConfiguracionImpresion` hace `WHERE id = ?`
  con null y no actualiza. Devolver la fila insertada o asignar el id.

- [x] **29. `DatabaseService.close()` no resetea `_database`.**
  `lib/services/database_service.dart:968-970`: tras cerrar, el getter sigue
  devolviendo la instancia cerrada y falla en tests/reopen. Guardar referencia
  local, cerrar y setear `_database = null` en `finally`.

- [x] **30. `ConfiguracionImpresion.copyWith` no puede limpiar `impresoraNombre`.**
  `lib/models/configuracion_impresion.dart:69` usa
  `impresoraNombre ?? this.impresoraNombre`, pero
  `configuracion_impresion_screen.dart:101` pasa `null` al elegir “impresora por
  defecto”; queda el nombre viejo en DB. Agregar `clearImpresoraNombre` como en
  `GoogleDriveConfig`.

- [x] **31. Don José pierde el tipo si el número queda vacío.**
  `lib/screens/editar_cierre_screen.dart` (~620-690): al editar sin número,
  `numeroGuardado` queda null y se pierde `'Boleta'`/`'Factura'`. Persistir el
  tipo aunque no haya número.

- [x] **32. `Tarjeta.fromMap` castea `map['monto'] as double`.**
  `lib/models/tarjeta.dart:33`: SQLite puede devolver `int` para montos enteros
  → crash. Usar `as num` + `toDouble()` como el resto de los modelos.

- [x] **33. Totales de tarjetas inconsistentes en PDF y térmico.**
  `lib/services/pdf_service.dart` (~149-154, 205-206, 371-376) y
  `thermal_print_service.dart` (~193-204): el total general usa `totalTarjetas`
  (incluye tarjetas individuales), pero la sección visible muestra
  `cierre.tarjetas`/`tarjetasPago`. Con tarjetas individuales el resumen no cuadra.

## P1 — Alto (seguridad, actualizador, UI que engaña o pierde estado)

- [x] **18. `setState` tras `await` sin `mounted`.**
  `cierre_diario_screen.dart:356,397,460,507` y en
  historial/configuración/edición (`historial_cierres_screen.dart:60,65`;
  `configuracion_impresion_screen.dart:38,48,...`;
  `editar_cierre_screen.dart:119,133`; Google Drive `64,118,148,...`).
  Además `initState` dispara `_cargarPreferencias()` y `_cargarCierreActual()`
  en paralelo (`336-338`).

- [x] **19. Carrera al cargar impresora y configuración duplicada.**
  `configuracion_impresion_screen.dart:29` lanza `_configuracion` y
  `_cargarImpresoras()` en paralelo; la segunda lee `impresoraNombre` aún nulo y
  selecciona `impresoras.first`, sobrescribiendo la configurada al guardar.
  Además el selector del diálogo de cierre guarda en Prefs
  (`cierre_diario_screen.dart:3559,3751`) pero la impresión directa lee de la DB
  (`4013`), configuración muerta.

- [x] **20. "Cerrar" en Configuración no revierte cambios.**
  Muta estado en memoria (`cierre_diario_screen.dart:3265-3308,3606-3608,3642-3644`)
  y el botón Cerrar solo hace `pop` (`3721-3724`).

- [x] **21. Transferencias guardan el mismo dato en columnas distintas según botón.**
  Guarda en `rut` (línea 1211) o `numero` (línea 1185); la edición
  (`editar_cierre_screen.dart:458`) lee `rut` ignorando `numero`.

- [x] **22. Historial no se refresca tras editar.**
  `EditarCierreScreen` nunca hace `Navigator.pop(true)` y
  `historial_cierres_screen.dart:105` solo recarga si `resultado == true`.

- [x] **24. Resultado de impresión ignorado.**
  `Printing.layoutPdf` devuelve `Future<bool>` y no se comprueba
  (`cierre_diario_screen.dart:3928-3965`, `historial_cierres_screen.dart:233-241`):
  cancelar el diálogo igual loguea "enviado exitosamente" y muestra snackbar
  verde. Si falla un documento a mitad de la lista, aborta los siguientes
  (impresión parcial, `3950/4140`).

- [x] **25. Mensajes de éxito falsos.**
  Fallo de Drive solo se loguea pero el snackbar sale verde
  (`cierre_diario_screen.dart:4305-4326`); "PDF guardado exitosamente en 0
  ubicaciones" (`pdf_service.dart:107`, `thermal_print_service.dart:972`);
  historial anuncia PDF guardado con lista vacía.

- [x] **34. Updater: release sin asset Windows se reporta como “al día”.**
  `lib/services/update_service.dart:30`: `checkForUpdates()` devuelve `null` si
  no encuentra el zip → la UI muestra “última versión”. Lanzar error/estado
  específico. Además `_findWindowsAsset` (`55`) exige `windows` en el nombre del
  zip; nombres alternativos no se detectan.

- [x] **35. Updater: verificación de integridad opcional.**
  Si el asset de GitHub no trae `digest`, `sha256` queda null y no se verifica
  nada (`update_service.dart:33-36,105`). Exigir digest o abortar con error claro.

- [x] **36. Updater: ZIP completo en memoria.**
  `update_service.dart:95-114` usa `bytes.addAll` y luego
  `sha256.convert(bytes)`: pico de RAM para zips grandes. Streamear a archivo
  temporal y usar `sha256.startChunkedConversion`.

- [x] **37. Updater: rollback parcial del `.bat`.**
  Solo respalda el `.exe` (`update_service.dart:185`); si `xcopy` falla a mitad,
  quedan archivos nuevos y viejos mezclados y solo se restaura el exe. Usar
  staging/rename o backup completo con rollback.

- [x] **38. `UpdateService.currentVersion` hardcodeado.**
  `update_service.dart:12-13` = `'1.0.9'` vs `pubspec.yaml` `1.0.9+10`; puede
  desincronizarse. Generar constante de build o usar `package_info_plus`.

- [x] **39. Sanitización incompleta en logs.**
  `logger_service.dart`: `_sanitize` solo se aplica a `message`; `error`
  (`Error: $error`), `logUserAction` (details) y `logSessionEvent` (cajero) no se
  sanitizan. Errores de sqflite/http/OAuth pueden persistir PII/secretos.

- [x] **40. Drive loguea PII.**
  `lib/services/google_drive_service.dart` registra `rutaSubcarpetas` (incluye
  nombre del cajero), `nombreArchivo`, `nombreCarpeta` y `webViewLink`. Reducir o
  sanitizar.

- [x] **41. Residual de 14/15: credenciales Drive en texto plano y subida parcial.**
  `client_secret`, `access_token` y `refresh_token` siguen sin cifrar en SQLite
  (`google_drive_config.dart:29-31`). Solo se sube `rutasGuardadas.first`
  (`cierre_diario_screen.dart:4259`). Los logs de RUT/montos ya se redujeron en DB
  y se sanitizan parcialmente (ver 39).

## P2 — Medio (validaciones, robustez y datos)

- [x] **42. Montos 0 permitidos en ediciones.**
  `_editarBoletaCredito`, `_editarPago` y `_editarMovimiento` en
  `editar_cierre_screen.dart` aceptan 0; validar > 0 como en alta/factura.

- [x] **43. Filtro de fechas del historial.**
  `historial_cierres_screen.dart:44-77`: falta guard `mounted` tras awaits;
  `_fechaFin!.add(Duration(days:1))` con `isAfter` incluye el límite exacto de
  la medianoche siguiente.

- [x] **44. `imprimirFacturasMixtas` sin checkbox en UI.**
  El modelo lo soporta y `thermal_print_service.dart:878` lo usa, pero no hay
  toggle en `_mostrarDialogoConfiguracion`. Verificar si es intencional.

- [x] **45. Rutas de archivo con datos del usuario sin sanitizar.**
  `nombreCajero` se concatena crudo en la ruta de carpetas
  (`pdf_service.dart:68,77,93`); caracteres inválidos de Windows o `..` rompen
  la escritura o permiten escapar del directorio base. El PDF se sobrescribe con
  nombre fijo `Cierre_fecha_SesionN.pdf` (`63-65`): editar/recerrar pisa el original.

- [x] **46. Fallo en ruta de servidor oculta guardado local.**
  `pdf_service.dart:83-114` usa el mismo `try` y `rethrow`. Además varios flujos
  hacen `await` de DB sin `try/catch` (p. ej. `editar_cierre_screen.dart:219,247`,
  `historial_cierres_screen.dart:119`).

- [x] **47. Validación de RUT, hora y fechas laxa.**
  Acepta `0-0` o `1-9` (`cierre_diario_screen.dart:220-258`); no valida formato
  de hora (`99:99`) ni fechas fin < inicio en historial.

- [x] **48. Lógica de negocio hardcodeada.**
  Apertura `'150000'` por defecto (`cierre_diario_screen.dart:3790`) y
  `cierre.efectivo - 150000` en el ticket de entrega
  (`thermal_print_service.dart:580`), que puede imprimir negativo.

- [x] **49. Documentos PDF vacíos encolados.**
  `thermal_print_service.dart:330-332,884,898` arma documentos aunque no haya
  facturas.

- [x] **50. `main.dart` sin manejo de errores de inicialización.**
  Fallos de logger/DB/ffi abortan sin mensaje controlado.

## P3 — Bajo (mantenibilidad, pruebas, accesibilidad y empaquetado)

> Parcial 51/53/55: ver notas al final de cada ítem.

- [x] **51. Archivos monolíticos inmanejables.**
  `cierre_diario_screen.dart` ~4230 líneas, `editar_cierre_screen.dart` ~1964,
  `thermal_print_service.dart` ~988. Lógica de negocio, UI, DB, impresión y Drive
  mezcladas; `provider` está en `pubspec.yaml` pero no se usa (estado en
  `setState`). Formularios e impresión duplicados 3-5 veces.

- [x] **52. Lógica de totales y `_formatCurrency` duplicada.**
  Duplicada entre PDF y térmico; divergencia ya visible en el punto 33. Unificar
  en una fuente de verdad.

- [x] **53. Accesibilidad.**
  Botones de editar/eliminar de ~18 px sin padding mínimo (48 dp), textos de
  10-13 px, categorías distinguidas solo por color, sin `Semantics`.

- [x] **54. Empaquetado Windows.**
  Metadata genérica (`com.example`, título `control_cierre`,
  `windows/runner/main.cpp:33`, `Runner.rc`), sin single-instance lock (dos
  instancias pueden crear sesiones/DB duplicadas).

- [x] **55. Cobertura de tests insuficiente.**
  Solo smoke test y `test/pdf_service_test.dart`. Faltan tests de updater
  (zip-slip, hash, versiones), logger (sanitización/deadlock), DB/migraciones,
  Drive query escaping, RUT, cálculos y flujos de guardado.

- [x] **56. Issues de `flutter analyze` (ordenados: warnings primero, luego infos por archivo:línea).**
  - `lib/screens/editar_cierre_screen.dart:269:69` — warning `dead_null_aware_expression`:
    `??` sobre un operando que no puede ser null; quitar el `??` y el operando derecho.
  - `lib/screens/editar_cierre_screen.dart:363:67` — warning `dead_null_aware_expression`:
    mismo caso; quitar el `??` y el operando derecho.
  - `lib/main.dart:2:1`, `lib/screens/cierre_diario_screen.dart:4:1`,
    `lib/screens/configuracion_google_drive_screen.dart:2:1`,
    `lib/screens/configuracion_impresion_screen.dart:1:1`,
    `lib/screens/editar_cierre_screen.dart:1:1`,
    `lib/screens/historial_cierres_screen.dart:1:1`,
    `lib/widgets/update_dialog.dart:1:1` — `deprecated_member_use`:
    `package:flutter/material.dart` deprecado; migrar a
    `package:material_ui/material_ui.dart`.
  - `lib/main.dart:37:9` — `deprecated_member_use`: `GlobalMaterialLocalizations`
    deprecado; usar el de `package:material_ui/material_ui.dart`.
  - `lib/main.dart:39:9` — `deprecated_member_use`: `GlobalCupertinoLocalizations`
    deprecado; usar el de `package:cupertino_ui/cupertino_ui.dart`.
  - `lib/screens/cierre_diario_screen.dart:3270:27` — `deprecated_member_use`:
    `value` deprecado; usar `initialValue` en el campo de formulario.
  - `lib/screens/editar_cierre_screen.dart:618:27` — `avoid_init_to_null`:
    inicialización redundante a `null`; quitar el inicializador.

- [x] **57. Dependencias a revisar.**
  `dependency_overrides` para `archive`, `material_color_utilities` y `test_api`;
  A confirmar antes de actualizar Flutter. `provider` sin uso (ver 51).

## Estado de verificación (2026-12-16)

- `flutter analyze --no-pub`: sin issues.
- `flutter test --no-pub`: 17 tests en verde (`test/pdf_service_test.dart`, `test/widget_test.dart`, `test/validaciones_test.dart`, `test/cierre_totales_test.dart`, `test/update_service_test.dart`, `test/logger_service_test.dart`, `test/database_service_test.dart`, `test/google_drive_service_test.dart`).
- **51:** pantallas divididas con `part`/extensiones (`cierre_diario_*`, `editar_cierre_*`), servicio térmico separado en `thermal_print_service.dart` + `thermal_print_tickets.dart`, widgets compartidos en `cierre_widgets.dart`, formatters en `input_formatters.dart`, totales/formato/validaciones centralizados; se eliminó `provider`.
- **53:** `IconButton` con área mínima 48 dp y tooltip, textos explícitos ≥14 px y `Semantics` en encabezados de secciones, paneles, totales y categorías; las categorías ya no dependen solo del color (incluyen etiqueta textual).
- **55:** cubiertos RUT/hora, totales, comparación de versiones, selección de asset, zip-slip, sanitización/no-bloqueo del logger, configuración de impresión, transacciones de auditoría y guardado de edición de cierre, y escaping de queries de Drive.
- Punto 41: credenciales/tokens de Drive migrados a `flutter_secure_storage` (se limpian las columnas SQLite), y la subida a Drive recorre todas las rutas generadas.
- Dependencias: se quitaron `provider`, `cupertino_icons` y todos los `dependency_overrides`; se agregaron `material_ui`, `cupertino_ui`, `package_info_plus` y `flutter_secure_storage`.
- Nota de empaquetado: `git push` no se ejecutó por restricción de la sesión.
