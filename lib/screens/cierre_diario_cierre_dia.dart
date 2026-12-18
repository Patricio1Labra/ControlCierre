part of 'cierre_diario_screen.dart';

extension _CierreDiarioCierreDia on _CierreDiarioScreenState {
  Future<void> _mostrarDialogoCerrarDia() async {
    // Cargar el nombre del cajero guardado

    final nombreCajeroGuardado = await PreferencesService.getNombreCajero();

    if (!mounted) return;

    final aperturaCajaController = TextEditingController();

    final tarjetasController = TextEditingController();

    final tarjetaPagoController = TextEditingController();

    final efectivoController = TextEditingController();

    final nombreCajeroController =
        TextEditingController(text: nombreCajeroGuardado);

    String? errorMessage;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          Future<void> validarYProcesar(String accion) async {
            final nombreCajero = nombreCajeroController.text.trim();

            // Validar campos

            if (nombreCajero.isEmpty) {
              setStateDialog(() {
                errorMessage = 'Debe ingresar el nombre del cajero';
              });

              return;
            }

            // Si hay apertura de caja, debe haber efectivo

            if (aperturaCajaController.text.isNotEmpty &&
                efectivoController.text.isEmpty) {
              setStateDialog(() {
                errorMessage =
                    'Si hay apertura de caja, debe ingresar el total de efectivo';
              });

              return;
            }

            // Capturar contextos antes de operaciones async

            final messenger = ScaffoldMessenger.of(context);

            final navigator = Navigator.of(context);

            // Guardar el nombre del cajero para la próxima vez

            await PreferencesService.saveNombreCajero(nombreCajero);

            final apertura = _monto(aperturaCajaController.text);

            final tarjetasPOS = _monto(tarjetasController.text);

            final tarjetaPago = _monto(tarjetaPagoController.text);

            final efectivo = _monto(efectivoController.text);

            if (accion == 'print') {
              // Imprimir con diálogo (layoutPdf)

              try {
                await logger.info(
                    'UI', '========== INICIO IMPRESIÓN CON DIÁLOGO ==========');

                await logger.info('UI',
                    'Sesión: ${_cierreActual!.numeroSesion}, Cajero: $nombreCajero, Caja: $_nombreCaja');

                await logger.info('UI',
                    'Apertura: $apertura, Tarjetas POS: $tarjetasPOS, Tarjetas Pago: $tarjetaPago, Efectivo: $efectivo');

                final cierreConDatos = _cierreActual!.copyWith(
                  fecha: DateTime.now(),
                  nombreCajero: nombreCajero,
                  aperturaCaja: apertura,
                  tarjetas: tarjetasPOS,
                  tarjetasPago: tarjetaPago,
                  efectivo: efectivo,
                );
                await _db.updateCierre(cierreConDatos);
                if (mounted) {
                  _actualizarEstado(() {
                    _cierreActual = cierreConDatos;
                  });
                }

                // Cargar correcciones si existen

                final correcciones =
                    await _db.getCorreccionesByCierre(_cierreActual!.id!);

                await logger.info(
                    'UI', 'Correcciones cargadas: ${correcciones.length}');

                // Cargar configuración de impresión

                final configuracion = await _db.getConfiguracionImpresion();

                await logger.info('UI', 'Configuración de impresión cargada');

                // Generar todos los documentos usando la función unificada

                await logger.info('UI', 'Generando documentos térmicos...');

                final documentos =
                    await ThermalPrintService.generarTodosLosDocumentos(
                  cierre: cierreConDatos,
                  facturas: _facturas,
                  boletasCredito: _boletasCredito,
                  pagos: _pagos,
                  transferencias: _transferencias,
                  cheques: _cheques,
                  depositos: _depositos,
                  notasCredito: _notasCredito,
                  nombreCaja: _nombreCaja,
                  correcciones: correcciones,
                  tarjetas: _tarjetas,
                  donJose: _donJose,
                  otrosEntrada: _otrosEntrada,
                  otrosSalida: _otrosSalida,
                  mostrarCorrecciones: true,
                  configuracion: configuracion,
                );

                await logger.info('UI',
                    '${documentos.length} documentos generados correctamente');

                // Imprimir cada documento generado

                await logger.info('UI',
                    'Iniciando impresión de ${documentos.length} documentos...');

                for (int i = 0; i < documentos.length; i++) {
                  final doc = documentos[i];

                  String nombreDoc =
                      'Documento_${i + 1}_Sesion${_cierreActual!.numeroSesion}';

                  await logger.info('UI',
                      'Imprimiendo documento ${i + 1}/${documentos.length}: $nombreDoc');

                  try {
                    final impreso = await Printing.layoutPdf(
                      onLayout: (format) async {
                        await logger.debug('UI',
                            'Formato de página: ${format.width}x${format.height}');

                        final bytes = await doc.save();

                        await logger.info('UI',
                            'Documento $nombreDoc guardado: ${bytes.length} bytes');

                        return bytes;
                      },
                      name: nombreDoc,
                    );
                    if (!impreso) {
                      await logger.warning('UI',
                          'Impresión cancelada en documento $nombreDoc');
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Impresión cancelada'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }

                    await logger.info('UI',
                        'Documento $nombreDoc enviado a impresora exitosamente');
                  } catch (e, stackTrace) {
                    await logger.error(
                        'UI', 'Error al imprimir documento $nombreDoc',
                        error: e, stackTrace: stackTrace);

                    rethrow;
                  }
                }

                await logger.info('UI',
                    '========== IMPRESIÓN COMPLETADA EXITOSAMENTE ==========');

                if (!mounted) return;

                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Documentos enviados a impresora'),
                    backgroundColor: Colors.green,
                    duration: Duration(seconds: 2),
                  ),
                );
              } catch (e, stackTrace) {
                await logger.error(
                    'UI', '========== ERROR EN IMPRESIÓN ==========',
                    error: e, stackTrace: stackTrace);

                if (!mounted) return;

                messenger.showSnackBar(
                  SnackBar(
                    content: Text('Error al imprimir: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            } else if (accion == 'directprint') {
              // Impresión directa (directPrintPdf) - EXPERIMENTAL

              try {
                await logger.info(
                    'UI', '========== INICIO IMPRESIÓN DIRECTA ==========');

                await logger.info('UI',
                    'Sesión: ${_cierreActual!.numeroSesion}, Cajero: $nombreCajero, Caja: $_nombreCaja');

                await logger.info('UI', 'Impresora guardada: $_printerName');

                final cierreConDatos = _cierreActual!.copyWith(
                  fecha: DateTime.now(),
                  nombreCajero: nombreCajero,
                  aperturaCaja: apertura,
                  tarjetas: tarjetasPOS,
                  tarjetasPago: tarjetaPago,
                  efectivo: efectivo,
                );
                await _db.updateCierre(cierreConDatos);
                if (mounted) {
                  _actualizarEstado(() {
                    _cierreActual = cierreConDatos;
                  });
                }

                // Cargar correcciones si existen

                final correcciones =
                    await _db.getCorreccionesByCierre(_cierreActual!.id!);

                await logger.info(
                    'UI', 'Correcciones cargadas: ${correcciones.length}');

                // Cargar configuración de impresión
                final configuracion = await _db.getConfiguracionImpresion();

                await logger.info('UI', 'Configuración de impresión cargada');
                await logger.info('UI',
                    'Modo impresora: ${configuracion.usarImpresoraPorDefecto ? "Por defecto" : "Específica: ${configuracion.impresoraNombre ?? "No configurada"}"}');

                // Obtener impresora según configuración
                Printer? impresora;

                try {
                  await logger.info('UI', 'Listando impresoras disponibles...');

                  final impresoras = await Printing.listPrinters();

                  await logger.info(
                      'UI', 'Impresoras encontradas: ${impresoras.length}');

                  for (final p in impresoras) {
                    await logger.debug('UI',
                        '  - ${p.name} (${p.isDefault ? "por defecto" : "no predeterminada"})');
                  }

                  if (impresoras.isEmpty) {
                    await logger.warning(
                        'UI', 'No se encontraron impresoras disponibles');
                  } else {
                    if (configuracion.usarImpresoraPorDefecto) {
                      // Usar impresora por defecto del sistema
                      impresora = impresoras.firstWhere(
                        (p) => p.isDefault,
                        orElse: () => impresoras.first,
                      );
                      await logger.info('UI',
                          'Usando impresora por defecto: ${impresora.name}');
                    } else {
                      // Usar impresora específica configurada
                      final nombreBuscado = configuracion.impresoraNombre;
                      if (nombreBuscado != null && nombreBuscado.isNotEmpty) {
                        try {
                          impresora = impresoras.firstWhere(
                            (p) => p.name == nombreBuscado,
                          );
                          await logger.info('UI',
                              'Impresora específica encontrada: ${impresora.name}');
                        } catch (e) {
                          // Si no se encuentra la impresora configurada, usar la primera disponible
                          impresora = impresoras.first;
                          await logger.warning('UI',
                              'Impresora "$nombreBuscado" no encontrada, usando: ${impresora.name}');
                        }
                      } else {
                        // Si no hay nombre configurado, usar la primera disponible
                        impresora = impresoras.first;
                        await logger.warning('UI',
                            'No hay impresora configurada, usando: ${impresora.name}');
                      }
                    }
                  }
                } catch (e, stackTrace) {
                  await logger.error('UI', 'Error al listar impresoras',
                      error: e, stackTrace: stackTrace);

                  impresora = null;
                }

                // Generar todos los documentos usando la función unificada

                await logger.info('UI', 'Generando documentos térmicos...');

                final documentos =
                    await ThermalPrintService.generarTodosLosDocumentos(
                  cierre: cierreConDatos,
                  facturas: _facturas,
                  boletasCredito: _boletasCredito,
                  pagos: _pagos,
                  transferencias: _transferencias,
                  cheques: _cheques,
                  depositos: _depositos,
                  notasCredito: _notasCredito,
                  nombreCaja: _nombreCaja,
                  correcciones: correcciones,
                  tarjetas: _tarjetas,
                  donJose: _donJose,
                  otrosEntrada: _otrosEntrada,
                  otrosSalida: _otrosSalida,
                  mostrarCorrecciones: true,
                  configuracion: configuracion,
                );

                await logger.info('UI',
                    '${documentos.length} documentos generados correctamente');

                // Imprimir cada documento generado

                if (impresora != null) {
                  await logger.info('UI',
                      'Iniciando impresión directa de ${documentos.length} documentos en ${impresora.name}...');

                  for (int i = 0; i < documentos.length; i++) {
                    final doc = documentos[i];

                    String nombreDoc =
                        'Documento_${i + 1}_Sesion${_cierreActual!.numeroSesion}';

                    await logger.info('UI',
                        'Imprimiendo directamente documento ${i + 1}/${documentos.length}: $nombreDoc');

                    try {
                      final impreso = await Printing.directPrintPdf(
                        printer: impresora,
                        onLayout: (format) async {
                          await logger.debug('UI',
                              'Formato de página: ${format.width}x${format.height}');

                          final bytes = await doc.save();

                          await logger.info('UI',
                              'Documento $nombreDoc guardado: ${bytes.length} bytes');

                          return bytes;
                        },
                        name: nombreDoc,
                      );
                      if (!impreso) {
                        await logger.warning('UI',
                            'Impresión directa cancelada en documento $nombreDoc');
                        messenger.showSnackBar(
                          const SnackBar(
                            content: Text('Impresión cancelada'),
                            backgroundColor: Colors.orange,
                          ),
                        );
                        return;
                      }

                      await logger.info('UI',
                          'Documento $nombreDoc enviado directamente a ${impresora.name}');
                    } catch (e, stackTrace) {
                      await logger.error('UI',
                          'Error al imprimir directamente documento $nombreDoc',
                          error: e, stackTrace: stackTrace);

                      rethrow;
                    }
                  }

                  await logger.info('UI',
                      '========== IMPRESIÓN DIRECTA COMPLETADA ==========');
                } else {
                  await logger.warning('UI',
                      'No hay impresora disponible para impresión directa');
                }

                if (!mounted) return;

                messenger.showSnackBar(
                  SnackBar(
                    content: Text(impresora != null
                        ? 'Documentos enviados a ${impresora.name}'
                        : 'No hay impresora configurada'),
                    backgroundColor:
                        impresora != null ? Colors.green : Colors.orange,
                    duration: const Duration(seconds: 2),
                  ),
                );
              } catch (e, stackTrace) {
                await logger.error(
                    'UI', '========== ERROR EN IMPRESIÓN DIRECTA ==========',
                    error: e, stackTrace: stackTrace);

                if (!mounted) return;

                messenger.showSnackBar(
                  SnackBar(
                    content: Text('Error al imprimir directamente: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            } else if (accion == 'pdf') {
              // Cerrar sesión y guardar PDF

              // Primero generar el PDF; solo si se genera bien se cierra la sesión.
              final cierreActualizado = _cierreActual!.copyWith(
                fecha: DateTime.now(),
                nombreCajero: nombreCajero,
                aperturaCaja: apertura,
                tarjetas: tarjetasPOS,
                tarjetasPago: tarjetaPago,
                efectivo: efectivo,
                cerrada: true,
              );

              try {
                // Combinar otros entrada y salida en una sola lista

                final otros = [..._otrosEntrada, ..._otrosSalida];

                // Cargar correcciones si existen

                final correcciones =
                    await _db.getCorreccionesByCierre(cierreActualizado.id!);

                final rutasGuardadas = await PdfService.generarYGuardarPdf(
                  cierreActualizado,
                  _facturas,
                  _boletasCredito,
                  _pagos,
                  _transferencias,
                  _cheques,
                  _depositos,
                  _notasCredito,
                  otros,
                  _donJose,
                  _rutaGuardadoLocal,
                  _rutaGuardadoServidor,
                  _nombreCaja,
                  correcciones,
                  _tarjetas,
                );

                // PDF generado: recién ahora persistir el cierre en una transacción
                await _db.cerrarCierre(cierreActualizado);
                if (mounted) {
                  _actualizarEstado(() {
                    _cierreActual = cierreActualizado;
                  });
                }

                if (!mounted) return;

                String mensaje;

                if (rutasGuardadas.isEmpty) {
                  mensaje =
                      'Por favor configure las rutas de guardado en Configuración';
                } else {
                  mensaje =
                      'Sesión cerrada. PDF generado correctamente:\n${rutasGuardadas.join('\n')}';
                }

                // Intentar subir a Google Drive si está configurado

                bool driveSubidaExitosa = false;
                bool driveFallo = false;

                try {
                  final driveConfig = await _db.getGoogleDriveConfig();

                  if (driveConfig != null &&
                      driveConfig.estaConfigurada &&
                      driveConfig.subirAutomaticamente) {
                    await logger.info(
                        'UI', 'Iniciando subida a Google Drive...');

                    final driveService = GoogleDriveService();

                    final inicializado =
                        await driveService.inicializar(driveConfig);

                    if (inicializado && rutasGuardadas.isNotEmpty) {
                      var subidos = 0;
                      for (final ruta in rutasGuardadas) {
                        final archivo = File(ruta);
                        if (!await archivo.exists()) continue;

                        final pdfBytes = await archivo.readAsBytes();
                        final nombreArchivo = archivo.uri.pathSegments.last;

                        // Extraer cajero/anio/mes si la ruta tiene esa estructura
                        String? rutaSubcarpetas;
                        final pathSegments = archivo.uri.pathSegments;
                        if (pathSegments.length >= 4) {
                          rutaSubcarpetas = pathSegments
                              .sublist(pathSegments.length - 4,
                                  pathSegments.length - 1)
                              .join('/');
                        }

                        await logger.info(
                            'UI', 'Subiendo PDF a Google Drive...');

                        final archivoId = await driveService.subirPDF(
                          pdfBytes: pdfBytes,
                          nombreArchivo: nombreArchivo,
                          carpetaId: driveConfig.carpetaId,
                          rutaSubcarpetas: rutaSubcarpetas,
                        );

                        if (archivoId != null) {
                          subidos++;
                        } else {
                          await logger.warning('UI',
                              'No se pudo subir un archivo a Google Drive');
                        }
                      }

                      if (subidos > 0) {
                        driveSubidaExitosa = true;
                        await logger.info('UI',
                            'Archivos subidos a Google Drive: $subidos');
                        mensaje += '\n\nPDF subido a Google Drive';
                      }
                      if (subidos < rutasGuardadas.length) {
                        driveFallo = true;
                        await logger.warning('UI',
                            'Subida parcial a Google Drive: $subidos de ${rutasGuardadas.length}');
                      }
                    } else {
                      driveFallo = true;
                    }

                    driveService.cerrar();
                  }
                } catch (e, stackTrace) {
                  driveFallo = true;
                  await logger.error('UI', 'Error al subir a Google Drive',
                      error: e, stackTrace: stackTrace);

                  // No interrumpir el flujo si falla la subida a Drive
                }

                if (driveFallo && !driveSubidaExitosa) {
                  mensaje += '\n\nNo se pudo subir el PDF a Google Drive';
                } else if (driveFallo) {
                  mensaje += '\n\nSubida parcial a Google Drive';
                }

                messenger.showSnackBar(
                  SnackBar(
                    content: Text(mensaje),
                    backgroundColor:
                        rutasGuardadas.isEmpty || driveFallo
                            ? Colors.orange
                            : Colors.green,
                    duration: Duration(seconds: driveSubidaExitosa ? 5 : 4),
                  ),
                );

                // Crear automáticamente una nueva sesión después de cerrar

                await _cargarCierreActual();

                // Cerrar diálogo

                if (mounted) navigator.pop();
              } catch (e) {
                if (!mounted) return;

                messenger.showSnackBar(
                  SnackBar(
                    content: Text('Error: $e'),
                    backgroundColor: Colors.red,
                    duration: const Duration(seconds: 4),
                  ),
                );
              }
            }
          }

          return AlertDialog(
            title: Row(
              children: [
                const Expanded(child: Text('Cerrar Sesión')),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                  tooltip: 'Cancelar',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                ),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (errorMessage != null)
                  Container(
                    padding: const EdgeInsets.all(8),
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: Colors.orange),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.warning,
                            color: Colors.orange, size: 20),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            errorMessage!,
                            style: const TextStyle(color: Colors.black87),
                          ),
                        ),
                      ],
                    ),
                  ),
                TextField(
                  controller: nombreCajeroController,
                  autofocus: true,
                  decoration: const InputDecoration(
                    labelText: 'Nombre del Cajero',
                    border: OutlineInputBorder(),
                  ),
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  onChanged: (_) => setStateDialog(() => errorMessage = null),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: aperturaCajaController,
                  decoration: const InputDecoration(
                    labelText: 'Apertura Caja',
                    prefixText: '\$ ',
                  ),
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [PesoInputFormatter()],
                  onChanged: (_) => setStateDialog(() => errorMessage = null),
                ),
                if (_modoFerreteria) ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: tarjetasController,
                    decoration: InputDecoration(
                      labelText: _modoFerreteria
                          ? 'Tarjetas Venta'
                          : 'Total Tarjetas Venta',
                      prefixText: '\$ ',
                    ),
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    inputFormatters: [PesoInputFormatter()],
                    onChanged: (_) => setStateDialog(() => errorMessage = null),
                  ),
                ],
                const SizedBox(height: 12),
                TextField(
                  controller: tarjetaPagoController,
                  decoration: const InputDecoration(
                    labelText: 'Tarjetas Pago',
                    prefixText: '\$ ',
                  ),
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [PesoInputFormatter()],
                  onChanged: (_) => setStateDialog(() => errorMessage = null),
                ),
                TextField(
                  controller: efectivoController,
                  decoration: const InputDecoration(
                    labelText: 'Total Efectivo',
                    prefixText: '\$ ',
                  ),
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => validarYProcesar('pdf'),
                  inputFormatters: [PesoInputFormatter()],
                  onChanged: (_) => setStateDialog(() => errorMessage = null),
                ),
              ],
            ),
            actions: [
              ElevatedButton.icon(
                icon: const Icon(Icons.print),
                onPressed: () => validarYProcesar('print'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                ),
                label: const Text('Imprimir'),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.flash_on),
                onPressed: () => validarYProcesar('directprint'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  foregroundColor: Colors.white,
                ),
                label: const Text('Impresión Directa'),
              ),
              ElevatedButton.icon(
                icon: const Icon(Icons.picture_as_pdf),
                onPressed: () => validarYProcesar('pdf'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                ),
                label: const Text('Guardar y Cerrar'),
              ),
            ],
          );
        },
      ),
    );
    aperturaCajaController.dispose();
    tarjetasController.dispose();
    tarjetaPagoController.dispose();
    efectivoController.dispose();
    nombreCajeroController.dispose();
  }
}
