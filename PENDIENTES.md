# Pendientes — ControlCierre

Backlog de mejoras no críticas detectadas en la auditoría (puntos 17–25 + mantenibilidad).
Los puntos 1–16 ya fueron corregidos (14 y 15 parciales).

> Nota: las referencias `archivo:línea` son aproximadas respecto al estado previo a los
> fixes; verificar la ubicación exacta al abordar cada ítem.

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
