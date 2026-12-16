# Pendientes — ControlCierre

Backlog de mejoras no críticas detectadas en la auditoría (puntos 11–25 + mantenibilidad).
Los puntos críticos 1–10 ya fueron corregidos.

> Nota: las referencias `archivo:línea` son aproximadas respecto al estado previo a los
> fixes; verificar la ubicación exacta al abordar cada ítem.

## 2. Seguridad y actualización

- [ ] **11. Actualizador vulnerable (ZIP slip + sin integridad).**
  `lib/services/update_service.dart:115-126` extrae `file.name` directo a
  `extractDir.path/$filename` sin validar `..` ni rutas absolutas. No verifica
  hash/firma del ZIP descargado (`70-86`). El `.bat` (`133-166`) borra `*.exe`,
  `*.dll` y la carpeta `data` antes de copiar, sin backup ni rollback; si falla,
  la app queda inhabilitada. `_isNewerVersion` (`55-67`) revienta con tags no
  `x.y.z` (cae en `catch` y devuelve null). `currentVersion` hardcodeado
  (`10-11`) puede desincronizarse de `pubspec.yaml`.

- [ ] **12. Errores de red del updater se reportan como "estás al día".**
  `lib/services/update_service.dart:36-39` y `lib/widgets/update_dialog.dart:38`:
  cualquier fallo devuelve `null` y la UI muestra `upToDate`. El progreso de
  descarga (`onProgress`) se ignora por completo (`downloadUpdate`,
  `update_service.dart:70-86`), así que la barra queda en 0.

- [ ] **13. `update_dialog.dart:229-230` usa `context` después de `pop()`**
  (contexto desactivado) → posible excepción al mostrar el snackbar.

- [ ] **14. Credenciales de Google Drive en texto plano y logueadas.**
  `client_secret`, `access_token` y `refresh_token` se guardan sin cifrar en
  SQLite (`lib/models/google_drive_config.dart:29-31`);
  `lib/services/google_drive_service.dart:26,41` loguea Client ID y la URL OAuth
  completa en archivos de log en Documentos (`logger_service.dart`). Los logs
  también registran RUT y montos (`database_service.dart:601-602` y similares),
  PII persistida y exportable con `exportAllLogs`.

- [ ] **15. Fuga de cliente OAuth y query sin escapar.**
  `lib/services/google_drive_service.dart:342-347` `cerrar()` no cancela si falla
  el flujo; `lib/screens/configuracion_google_drive_screen.dart:219-282` solo
  cierra en el camino feliz. `buscarCarpeta`
  (`lib/services/google_drive_service.dart:289-293`) interpola el nombre de
  carpeta en la query de Drive sin escapar `'`: un cajero llamado `O'Brien`
  rompe la búsqueda/creación. Si falla la creación de carpetas (`192-195`), hace
  `break` y sube el PDF a la raíz en silencio. Solo se sube
  `rutasGuardadas.first` (`cierre_diario_screen.dart:4259`).

- [ ] **16. `updateGoogleDriveConfig` traga errores y devuelve 0**
  (`lib/services/database_service.dart:866-871`), pero la pantalla siempre
  muestra "✓ Configuración guardada"
  (`lib/screens/configuracion_google_drive_screen.dart:97`). Tampoco se puede
  borrar `carpetaId` por el `?? this.carpetaId` de
  `GoogleDriveConfig.copyWith` (`73`); y si solo se edita el Client ID con
  secret ya guardado, autentica con secret vacío (`131-137`).

## 3. Estado de UI y bugs de interacción

- [ ] **17. Controllers creados en cada `build()` borran lo escrito y hacen leak.**
  Los `_buildFormulario*` de `lib/screens/cierre_diario_screen.dart:677,886,1012,1138,1240,1393,1475,1614,1737`
  instancian `TextEditingController` en `build`; cualquier `setState` recrea los
  campos y pierde el texto digitado. Controllers de diálogos
  (`408,3209,3790-3799`) y `ScrollController` (`1912`) nunca se disponen.

- [ ] **18. `setState` tras `await` sin `mounted`.**
  `lib/screens/cierre_diario_screen.dart:356,397,460,507` y en
  historial/configuración/edición (`historial_cierres_screen.dart:60,65`;
  `configuracion_impresion_screen.dart:38,48,...`;
  `editar_cierre_screen.dart:119,133`; Google Drive `64,118,148,...`). La app
  dispara `_cargarPreferencias()` y `_cargarCierreActual()` en paralelo en
  `initState` (`336-338`).

- [ ] **19. Carrera al cargar impresora.**
  `lib/screens/configuracion_impresion_screen.dart:29` lanza `_configuracion` y
  `_cargarImpresoras()` en paralelo; la segunda lee `impresoraNombre` aún nulo y
  selecciona `impresoras.first`, sobrescribiendo la configurada al guardar.
  Además el selector de impresora del diálogo de cierre guarda en Prefs
  (`cierre_diario_screen.dart:3559,3751`) pero la impresión directa lee de la DB
  (`4013`), configuración muerta.

- [ ] **20. "Cerrar" en Configuración no revierte cambios.**
  Muta estado en memoria (`cierre_diario_screen.dart:3265-3308,3606-3608,3642-3644`)
  y el botón Cerrar solo hace `pop` (`3721-3724`).

- [ ] **21. Transferencias guardan el mismo dato en columnas distintas según botón.**
  Guarda en `rut` (línea 1211) o `numero` (línea 1185); la edición
  (`editar_cierre_screen.dart:458`) lee `rut` ignorando `numero`.

- [ ] **22. Historial no se refresca tras editar.**
  `EditarCierreScreen` nunca hace `Navigator.pop(true)` y
  `historial_cierres_screen.dart:105` solo recarga si `resultado == true`.

- [ ] **23. Auditoría no transaccional.**
  Los cambios de documentos se escriben directo a DB, pero las correcciones solo
  al pulsar Guardar (`editar_cierre_screen.dart:219,247,1092`); salir sin guardar
  deja datos modificados sin trazabilidad. Tras un primer guardado, las
  comparaciones siguen contra `widget.cierre` original (`1068`), registrando
  "antes" incorrecto. Vaciar un RUT conserva el anterior (`322`).

- [ ] **24. Resultado de impresión ignorado.**
  `Printing.layoutPdf` devuelve `Future<bool>` y no se comprueba
  (`cierre_diario_screen.dart:3928-3965`, `historial_cierres_screen.dart:233-241`):
  cancelar el diálogo igual loguea "enviado exitosamente" y muestra snackbar
  verde. Si falla un documento a mitad de la lista, aborta los siguientes
  (impresión parcial, `3950/4140`). Se encolan documentos PDF vacíos si no hay
  facturas (`thermal_print_service.dart:330-332,884,898`).

- [ ] **25. Mensajes de éxito falsos.**
  Fallo de Drive solo se loguea pero el snackbar sale verde
  (`cierre_diario_screen.dart:4305-4326`); "PDF guardado exitosamente en 0
  ubicaciones" (`pdf_service.dart:107`, `thermal_print_service.dart:972`);
  historial anuncia PDF guardado con lista vacía.

## 4. Mantenibilidad y calidad

- [ ] **Archivos monolíticos inmanejables:** `cierre_diario_screen.dart` 4487
  líneas, `editar_cierre_screen.dart` 1951, `thermal_print_service.dart` 982.
  Lógica de negocio, UI, DB, impresión y Drive mezcladas; `provider` está en
  `pubspec.yaml` pero no se usa (estado en `setState`). Código de formularios y de
  impresión duplicado 3-5 veces; la lógica repetida entre `onSubmitted` y
  `onPressed` ya divergió (punto 21).

- [ ] **Cálculo de totales y `_formatCurrency` duplicados en PDF y térmico, con
  divergencia latente:** el PDF muestra `cierre.tarjetas`/`tarjetasPago` pero suma
  las tarjetas individuales (`pdf_service.dart:149-154,205-206`); `insertTarjeta`
  no tiene ningún caller, así que esa lista siempre está vacía.
  `Tarjeta.fromMap` castea `map['monto'] as double` (frágil frente al resto que
  usa `as num`).

- [ ] **Lógica de negocio hardcodeada:** apertura `'150000'` por defecto
  (`cierre_diario_screen.dart:3790`) y `cierre.efectivo - 150000` en el ticket de
  entrega (`thermal_print_service.dart:580`), que puede imprimir negativo.

- [ ] **Rutas de archivo con datos del usuario sin sanitizar:** `nombreCajero` se
  concatena crudo en la ruta de carpetas (`pdf_service.dart:68,77,93`);
  caracteres inválidos de Windows o `..` rompen la escritura o permiten escapar
  del directorio base. El PDF se sobrescribe con nombre fijo
  `Cierre_fecha_SesionN.pdf` (`63-65`): editar/recerrar pisa el original.

- [ ] **Un fallo en la ruta de servidor oculta el guardado local**
  (`pdf_service.dart:83-114`, mismo `try` y `rethrow`). Un fallo en DB en varios
  flujos se `await` sin `try/catch` (p. ej. `editar_cierre_screen.dart:219,247`,
  `historial_cierres_screen.dart:119`).

- [ ] **Logger con costo por escritura:** `_writeLog` llama
  `_rotateLogsIfNeeded()` (stat + listado de directorio) en cada log
  (`logger_service.dart:144`), sin cola/mutex (escrituras concurrentes pueden
  interleaving); el logger no inicializado dispara `initialize()` desde el propio
  `_writeLog`.

- [ ] **Validación de RUT laxa:** acepta `0-0` o `1-9`
  (`cierre_diario_screen.dart:220-258`); no hay validación de formato de hora
  (`99:99`), ni fechas fin < inicio en historial.

- [ ] **Empaquetado:** metadata Windows genérica (`com.example`, título
  `control_cierre`, `windows/runner/main.cpp:33`, `Runner.rc`), sin
  single-instance lock (dos instancias pueden crear sesiones/DB duplicadas).

- [ ] **Accesibilidad:** botones de editar/eliminar de ~18 px sin padding mínimo
  (48 dp), textos de 10-13 px, categorías distinguidas solo por color, sin
  `Semantics`.

- [ ] **Sin tests:** única prueba es el smoke test; cero cobertura de cálculo de
  cierres, migraciones, PDF, RUT, conteos ni flujos de guardado. Dependencias con
  `dependency_overrides` (`archive`, `material_color_utilities`, `test_api`) que
  conviene revisar antes de actualizar Flutter.
