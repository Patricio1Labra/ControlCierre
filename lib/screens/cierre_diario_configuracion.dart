part of 'cierre_diario_screen.dart';

extension _CierreDiarioConfiguracion on _CierreDiarioScreenState {
  Future<void> _mostrarDialogoConfiguracion() async {
    final nombreCajaController = TextEditingController(text: _nombreCaja);
    var nombreCaja = _nombreCaja;
    var modoFerreteria = _modoFerreteria;
    final panelesVisibles = Map<String, bool>.from(_panelesVisibles);
    var rutaGuardadoLocal = _rutaGuardadoLocal;
    var rutaGuardadoServidor = _rutaGuardadoServidor;

    List<Printer> printers = [];
    ConfiguracionImpresion configuracionImpresion;
    var appVersion = '';
    try {
      configuracionImpresion = await _db.getConfiguracionImpresion();
      printers = await Printing.listPrinters();
      appVersion = await UpdateService.getCurrentVersion();
    } catch (e) {
      nombreCajaController.dispose();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cargar configuración: $e')),
      );
      return;
    }

    if (!mounted) {
      nombreCajaController.dispose();
      return;
    }

    var usarImpresoraPorDefecto =
        configuracionImpresion.usarImpresoraPorDefecto;
    String? selectedPrinter = configuracionImpresion.impresoraNombre ??
        (_printerName.isEmpty ? null : _printerName);
    if (!usarImpresoraPorDefecto &&
        printers.isNotEmpty &&
        (selectedPrinter == null ||
            !printers.any((p) => p.name == selectedPrinter))) {
      selectedPrinter = printers
          .firstWhere((p) => p.isDefault, orElse: () => printers.first)
          .name;
    }

    final accion = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: const Text('Configuración'),
            contentPadding: const EdgeInsets.all(24),
            insetPadding:
                const EdgeInsets.symmetric(horizontal: 200, vertical: 24),
            content: SizedBox(
              width: double.maxFinite,
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.only(right: 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // 1. NOMBRE DE LA CAJA

                      const Text('Nombre de la Caja',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),

                      const SizedBox(height: 12),

                      TextField(
                        controller: nombreCajaController,
                        decoration: const InputDecoration(
                          hintText: 'Ej: Caja 1, Caja Principal, etc.',
                          border: OutlineInputBorder(),
                        ),
                        onChanged: (value) {
                          setStateDialog(() {
                            nombreCaja = value;
                          });
                        },
                      ),

                      const SizedBox(height: 16),

                      const Divider(),

                      // 2. MODO FERRETERÍA

                      SwitchListTile(
                        title: const Text('Modo Ferretería'),
                        subtitle:
                            const Text('Numeración automática de facturas'),
                        value: modoFerreteria,
                        onChanged: (value) {
                          setStateDialog(() {
                            modoFerreteria = value;

                            // Si se activa modo ferretería, ocultar Don José y mostrar todos los demás

                            if (value) {
                              panelesVisibles['factura'] = true;

                              panelesVisibles['boleta_credito'] = true;

                              panelesVisibles['pago'] = true;

                              panelesVisibles['transferencia'] = true;

                              panelesVisibles['cheque'] = true;

                              panelesVisibles['deposito'] = true;

                              panelesVisibles['nota_credito'] = true;

                              panelesVisibles['otros'] = true;

                              panelesVisibles['don_jose'] = false;
                            }
                          });
                        },
                        contentPadding: EdgeInsets.zero,
                      ),

                      // 3. PANELES VISIBLES

                      const Divider(),
                      const Text('Paneles Visibles',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),
                      const SizedBox(height: 12),
                      CheckboxListTile(
                        title: const Text('Factura'),
                        value: panelesVisibles['factura'],
                        onChanged: (value) {
                          setStateDialog(() {
                            panelesVisibles['factura'] = value ?? true;
                          });
                        },
                        contentPadding: EdgeInsets.zero,
                      ),
                      CheckboxListTile(
                        title: const Text('Boleta Crédito'),
                        value: panelesVisibles['boleta_credito'],
                        onChanged: (value) {
                          setStateDialog(() {
                            panelesVisibles['boleta_credito'] = value ?? true;
                          });
                        },
                        contentPadding: EdgeInsets.zero,
                      ),
                      CheckboxListTile(
                        title: const Text('Pago'),
                        value: panelesVisibles['pago'],
                        onChanged: (value) {
                          setStateDialog(() {
                            panelesVisibles['pago'] = value ?? true;
                          });
                        },
                        contentPadding: EdgeInsets.zero,
                      ),
                      CheckboxListTile(
                        title: const Text('Transferencia'),
                        value: panelesVisibles['transferencia'],
                        onChanged: (value) {
                          setStateDialog(() {
                            panelesVisibles['transferencia'] = value ?? true;
                          });
                        },
                        contentPadding: EdgeInsets.zero,
                      ),
                      CheckboxListTile(
                        title: const Text('Cheque'),
                        value: panelesVisibles['cheque'],
                        onChanged: (value) {
                          setStateDialog(() {
                            panelesVisibles['cheque'] = value ?? true;
                          });
                        },
                        contentPadding: EdgeInsets.zero,
                      ),
                      CheckboxListTile(
                        title: const Text('Depósito'),
                        value: panelesVisibles['deposito'],
                        onChanged: (value) {
                          setStateDialog(() {
                            panelesVisibles['deposito'] = value ?? true;
                          });
                        },
                        contentPadding: EdgeInsets.zero,
                      ),
                      CheckboxListTile(
                        title: const Text('Nota Crédito'),
                        value: panelesVisibles['nota_credito'],
                        onChanged: (value) {
                          setStateDialog(() {
                            panelesVisibles['nota_credito'] = value ?? true;
                          });
                        },
                        contentPadding: EdgeInsets.zero,
                      ),
                      CheckboxListTile(
                        title: const Text('Otros'),
                        value: panelesVisibles['otros'],
                        onChanged: (value) {
                          setStateDialog(() {
                            panelesVisibles['otros'] = value ?? true;
                          });
                        },
                        contentPadding: EdgeInsets.zero,
                      ),
                      if (!modoFerreteria)
                        CheckboxListTile(
                          title: const Text('Don José'),
                          value: panelesVisibles['don_jose'],
                          onChanged: (value) {
                            setStateDialog(() {
                              panelesVisibles['don_jose'] = value ?? true;
                            });
                          },
                          contentPadding: EdgeInsets.zero,
                        ),

                      const Divider(),

                      // 4. CONFIGURACIÓN DE IMPRESIÓN

                      const Text('Configuración de Impresión',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),

                      const SizedBox(height: 12),

                      const Text(
                        'Documentos a imprimir automáticamente al cerrar sesión:',
                        style: TextStyle(fontSize: 14, color: Colors.grey),
                      ),

                      const SizedBox(height: 12),

                      CheckboxListTile(
                        value: configuracionImpresion.imprimirFacturasContado,
                        onChanged: (value) {
                          setStateDialog(() {
                            configuracionImpresion =
                                configuracionImpresion.copyWith(
                              imprimirFacturasContado: value ?? true,
                            );
                          });
                        },
                        title: const Row(
                          children: [
                            Icon(Icons.receipt_long,
                                size: 20, color: Colors.blue),
                            SizedBox(width: 8),
                            Text('Facturas de Contado'),
                          ],
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),

                      CheckboxListTile(
                        value: configuracionImpresion.imprimirFacturasCredito,
                        onChanged: (value) {
                          setStateDialog(() {
                            configuracionImpresion =
                                configuracionImpresion.copyWith(
                              imprimirFacturasCredito: value ?? true,
                            );
                          });
                        },
                        title: const Row(
                          children: [
                            Icon(Icons.credit_card,
                                size: 20, color: Colors.blue),
                            SizedBox(width: 8),
                            Text('Facturas a Crédito'),
                          ],
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),

                      CheckboxListTile(
                        value: configuracionImpresion.imprimirFacturasMixtas,
                        onChanged: (value) {
                          setStateDialog(() {
                            configuracionImpresion =
                                configuracionImpresion.copyWith(
                              imprimirFacturasMixtas: value ?? true,
                            );
                          });
                        },
                        title: const Row(
                          children: [
                            Icon(Icons.receipt, size: 20, color: Colors.blue),
                            SizedBox(width: 8),
                            Text('Facturas Mixtas'),
                          ],
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),

                      CheckboxListTile(
                        value: configuracionImpresion.imprimirResumen,
                        onChanged: (value) {
                          setStateDialog(() {
                            configuracionImpresion =
                                configuracionImpresion.copyWith(
                              imprimirResumen: value ?? true,
                            );
                          });
                        },
                        title: const Row(
                          children: [
                            Icon(Icons.summarize, size: 20, color: Colors.blue),
                            SizedBox(width: 8),
                            Text('Resumen General'),
                          ],
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),

                      CheckboxListTile(
                        value: configuracionImpresion.imprimirTicketEntrega,
                        onChanged: (value) {
                          setStateDialog(() {
                            configuracionImpresion =
                                configuracionImpresion.copyWith(
                              imprimirTicketEntrega: value ?? true,
                            );
                          });
                        },
                        title: const Row(
                          children: [
                            Icon(Icons.local_shipping,
                                size: 20, color: Colors.blue),
                            SizedBox(width: 8),
                            Text('Ticket de Entrega'),
                          ],
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),

                      CheckboxListTile(
                        value: configuracionImpresion.imprimirDonJose,
                        onChanged: (value) {
                          setStateDialog(() {
                            configuracionImpresion =
                                configuracionImpresion.copyWith(
                              imprimirDonJose: value ?? true,
                            );
                          });
                        },
                        title: const Row(
                          children: [
                            Icon(Icons.person, size: 20, color: Colors.blue),
                            SizedBox(width: 8),
                            Text('Don José'),
                          ],
                        ),
                        contentPadding: EdgeInsets.zero,
                      ),

                      const SizedBox(height: 12),

                      // Seleccionar impresora

                      SwitchListTile(
                        title: const Text('Usar impresora por defecto'),
                        value:
                            usarImpresoraPorDefecto || selectedPrinter == null,
                        onChanged: (value) {
                          setStateDialog(() {
                            usarImpresoraPorDefecto = value;
                            if (!usarImpresoraPorDefecto &&
                                printers.isNotEmpty) {
                              selectedPrinter = printers
                                  .firstWhere((p) => p.isDefault,
                                      orElse: () => printers.first)
                                  .name;
                            }
                          });
                        },
                        contentPadding: EdgeInsets.zero,
                      ),
                      if (printers.isNotEmpty &&
                          !(usarImpresoraPorDefecto ||
                              selectedPrinter == null)) ...[
                        const SizedBox(height: 12),
                        DropdownButtonFormField<Printer>(
                          key: ValueKey(selectedPrinter),
                          initialValue:
                              printers.any((p) => p.name == selectedPrinter)
                                  ? printers
                                      .firstWhere((p) => p.name == selectedPrinter)
                                  : null,
                          decoration: const InputDecoration(
                            border: OutlineInputBorder(),
                            labelText: 'Seleccionar impresora',
                          ),
                          items: printers.map((Printer printer) {
                            return DropdownMenuItem<Printer>(
                              value: printer,
                              child: Text(printer.name,
                                  style: const TextStyle(fontSize: 14)),
                            );
                          }).toList(),
                          onChanged: (Printer? nuevaImpresora) {
                            setStateDialog(() {
                              selectedPrinter = nuevaImpresora?.name;
                            });
                          },
                        ),
                      ] else if (printers.isEmpty) ...[
                        const SizedBox(height: 12),
                        const Text('No se detectaron impresoras',
                            style: TextStyle(color: Colors.grey)),
                      ],

                      const SizedBox(height: 12),

                      const Divider(),

                      // 5. DIRECTORIOS

                      const Text('Directorios',
                          style: TextStyle(
                              fontWeight: FontWeight.bold, fontSize: 16)),

                      const SizedBox(height: 12),

                      const Text('Guardado Local',
                          style: TextStyle(fontWeight: FontWeight.bold)),

                      const SizedBox(height: 12),

                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              rutaGuardadoLocal.isEmpty
                                  ? 'No seleccionado'
                                  : rutaGuardadoLocal,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                          IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), 
                            icon: const Icon(Icons.folder_open),
                            onPressed: () async {
                              final selectedDirectory =
                                  await FilePicker.pickDirectory();

                              if (selectedDirectory != null) {
                                setStateDialog(() {
                                  rutaGuardadoLocal =
                                      selectedDirectory.toFilePath();
                                });
                              }
                            },
                            tooltip: 'Seleccionar carpeta',
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // Dirección guardado servidor

                      const Text('Guardado Servidor',
                          style: TextStyle(fontWeight: FontWeight.bold)),

                      const SizedBox(height: 12),

                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              rutaGuardadoServidor.isEmpty
                                  ? 'No seleccionado'
                                  : rutaGuardadoServidor,
                              style: const TextStyle(fontSize: 14),
                            ),
                          ),
                          IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), 
                            icon: const Icon(Icons.folder_open),
                            onPressed: () async {
                              final selectedDirectory =
                                  await FilePicker.pickDirectory();

                              if (selectedDirectory != null) {
                                setStateDialog(() {
                                  rutaGuardadoServidor =
                                      selectedDirectory.toFilePath();
                                });
                              }
                            },
                            tooltip: 'Seleccionar carpeta',
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      // Google Drive

                      const Text('Nube',
                          style: TextStyle(fontWeight: FontWeight.bold)),

                      const SizedBox(height: 12),

                      ElevatedButton.icon(
                        onPressed: () async {
                          await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  const ConfiguracionGoogleDriveScreen(),
                            ),
                          );
                        },
                        icon: const Icon(Icons.cloud),
                        label: const Text('Configurar Google Drive'),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 40),
                        ),
                      ),

                      const SizedBox(height: 12),

                      const Divider(),

                      // 6. VERSIÓN DE LA APLICACIÓN

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Versión de la aplicación',
                            style: TextStyle(fontSize: 14, color: Colors.grey),
                          ),
                          Text(
                            'v${appVersion.isEmpty ? '?' : appVersion}',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue,
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 12),

                      ElevatedButton.icon(
                        onPressed: () => Navigator.pop(context, 'updates'),
                        icon: const Icon(Icons.system_update),
                        label: const Text('Buscar actualizaciones'),
                        style: ElevatedButton.styleFrom(
                          minimumSize: const Size(double.infinity, 40),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cerrar'),
              ),
              ElevatedButton(
                onPressed: () async {
                  // Capturar contexts antes de async
                  final navigator = Navigator.of(context);
                  final messenger = ScaffoldMessenger.of(context);

                  final usarDefault =
                      usarImpresoraPorDefecto || selectedPrinter == null;
                  final configActualizada = configuracionImpresion.copyWith(
                    impresoraNombre: selectedPrinter,
                    clearImpresoraNombre: usarDefault,
                    usarImpresoraPorDefecto: usarDefault,
                  );

                  await PreferencesService.saveNombreCaja(nombreCaja);
                  await PreferencesService.saveModoFerreteria(modoFerreteria);
                  await PreferencesService.saveUltimoNumeroFactura(
                      _ultimoNumeroFactura);
                  await PreferencesService.savePanelesVisibles(panelesVisibles);
                  await PreferencesService.saveRutaLocal(rutaGuardadoLocal);
                  await PreferencesService.saveRutaServidor(rutaGuardadoServidor);
                  await PreferencesService.savePrinterName(
                      usarDefault ? '' : (selectedPrinter ?? ''));

                  await _db.updateConfiguracionImpresion(configActualizada);

                  if (!mounted) return;

                  _actualizarEstado(() {
                    _nombreCaja = nombreCaja;
                    _modoFerreteria = modoFerreteria;
                    _panelesVisibles
                      ..clear()
                      ..addAll(panelesVisibles);
                    _rutaGuardadoLocal = rutaGuardadoLocal;
                    _rutaGuardadoServidor = rutaGuardadoServidor;
                    _printerName =
                        usarDefault ? '' : (selectedPrinter ?? '');
                  });
                  _sugerirProximoNumeroFacturaSiCorresponde();

                  navigator.pop();

                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Configuración guardada'),
                      duration: Duration(seconds: 2),
                    ),
                  );
                },
                child: const Text('Guardar'),
              ),
            ],
          );
        },
      ),
    );
    nombreCajaController.dispose();
    if (!mounted) return;
    if (accion == 'updates') {
      await showManualUpdateDialog(context);
    }
  }

}
