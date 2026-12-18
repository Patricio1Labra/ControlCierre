part of 'editar_cierre_screen.dart';

extension _EditarCierreGuardarImprimir on _EditarCierreScreenState {
  Future<void> _guardarCambios() async {
    try {
      final textoEfectivo =
          _efectivoController.text.replaceAll('.', '').replaceAll(',', '');
      final nuevoEfectivo =
          double.tryParse(textoEfectivo) ?? _cierreActual.efectivo;

      final textoTarjetas =
          _tarjetasController.text.replaceAll('.', '').replaceAll(',', '');
      final nuevoTarjetas =
          double.tryParse(textoTarjetas) ?? _cierreActual.tarjetas;

      final correccionesCierre = <CorreccionCierre>[];

      if (nuevoEfectivo != _cierreActual.efectivo) {
        correccionesCierre.add(_crearCorreccion(
          'Corrección Efectivo: antes ${_formatCurrency(_cierreActual.efectivo)}, ahora ${_formatCurrency(nuevoEfectivo)}',
          'Efectivo',
          null,
          'monto',
          _formatCurrency(_cierreActual.efectivo),
          _formatCurrency(nuevoEfectivo),
        ));
      }

      if (nuevoTarjetas != _cierreActual.tarjetas) {
        correccionesCierre.add(_crearCorreccion(
          'Corrección Tarjetas: antes ${_formatCurrency(_cierreActual.tarjetas)}, ahora ${_formatCurrency(nuevoTarjetas)}',
          'Tarjetas',
          null,
          'monto',
          _formatCurrency(_cierreActual.tarjetas),
          _formatCurrency(nuevoTarjetas),
        ));
      }

      final cierreActualizado = _cierreActual
          .copyWith(efectivo: nuevoEfectivo, tarjetas: nuevoTarjetas);
      await _db.guardarEdicionCierre(cierreActualizado, correccionesCierre);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Cambios guardados exitosamente')),
        );
        _actualizarEstado(() {
          _cierreActual = cierreActualizado;
          _hasChanges = false;
        });
        await _cargarDatos();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error al guardar cambios: $e')),
        );
      }
    }
  }

  Future<void> _imprimirDialogo() async {
    try {
      // Cargar preferencias
      final rutaLocal = await PreferencesService.getRutaLocal();
      final rutaServidor = await PreferencesService.getRutaServidor();
      final nombreCaja = await PreferencesService.getNombreCaja();

      // Cargar correcciones y tarjetas
      final correcciones = await _db.getCorreccionesByCierre(_cierreActual.id!);
      final tarjetas = await _db.getTarjetasByCierre(_cierreActual.id!);

      // Combinar otros entrada y salida
      final otros = [..._otrosEntrada, ..._otrosSalida];

      // Generar PDF
      final rutasGuardadas = await PdfService.generarYGuardarPdf(
        _cierreActual,
        _facturas,
        _boletasCredito,
        _pagos,
        _transferencias,
        _cheques,
        _depositos,
        _notasCredito,
        otros,
        _donJose,
        rutaLocal,
        rutaServidor,
        nombreCaja,
        correcciones,
        tarjetas,
      );

      // Generar todos los documentos usando la función unificada
      // SIN mostrar correcciones (igual que la impresión original del cierre)
      final documentos = await ThermalPrintService.generarTodosLosDocumentos(
        cierre: _cierreActual,
        facturas: _facturas,
        boletasCredito: _boletasCredito,
        pagos: _pagos,
        transferencias: _transferencias,
        cheques: _cheques,
        depositos: _depositos,
        notasCredito: _notasCredito,
        nombreCaja: nombreCaja,
        correcciones: correcciones,
        tarjetas: tarjetas,
        donJose: _donJose,
        mostrarCorrecciones: false, // No mostrar correcciones en reimpresión
      );

      // Imprimir cada documento generado
      for (int i = 0; i < documentos.length; i++) {
        final doc = documentos[i];
        String nombreDoc =
            'Cierre_Sesion${_cierreActual.numeroSesion}_Doc${i + 1}';

        final impreso = await Printing.layoutPdf(
          onLayout: (format) async => doc.save(),
          name: nombreDoc,
        );
        if (!impreso) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Impresión cancelada'),
                backgroundColor: Colors.orange,
              ),
            );
          }
          return;
        }
      }

      if (!mounted) return;

      String mensaje;
      if (rutasGuardadas.isEmpty) {
        mensaje =
            'Impreso correctamente.\nConfigure las rutas de guardado en Configuración para guardar automáticamente.';
      } else {
        mensaje =
            'Impreso y guardado correctamente:\n${rutasGuardadas.join('\n')}';
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(mensaje)),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error al imprimir: $e'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _imprimirDirecto() async {
    try {
      // Cargar preferencias
      final rutaLocal = await PreferencesService.getRutaLocal();
      final rutaServidor = await PreferencesService.getRutaServidor();
      final nombreCaja = await PreferencesService.getNombreCaja();

      // Cargar correcciones y tarjetas
      final correcciones = await _db.getCorreccionesByCierre(_cierreActual.id!);
      final tarjetas = await _db.getTarjetasByCierre(_cierreActual.id!);

      // Combinar otros entrada y salida
      final otros = [..._otrosEntrada, ..._otrosSalida];

      // Guardar PDF
      await PdfService.generarYGuardarPdf(
        _cierreActual,
        _facturas,
        _boletasCredito,
        _pagos,
        _transferencias,
        _cheques,
        _depositos,
        _notasCredito,
        otros,
        _donJose,
        rutaLocal,
        rutaServidor,
        nombreCaja,
        correcciones,
        tarjetas,
      );

      // Cargar configuración de impresión
      final configuracion = await _db.getConfiguracionImpresion();

      // Obtener impresora según configuración
      Printer? impresora;
      try {
        final impresoras = await Printing.listPrinters();
        if (impresoras.isEmpty) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('No se encontraron impresoras disponibles'),
                backgroundColor: Colors.orange,
              ),
            );
          }
          return;
        }

        if (configuracion.usarImpresoraPorDefecto) {
          // Usar impresora por defecto del sistema
          impresora = impresoras.firstWhere(
            (p) => p.isDefault,
            orElse: () => impresoras.first,
          );
        } else {
          // Usar impresora específica configurada
          final nombreBuscado = configuracion.impresoraNombre;
          if (nombreBuscado != null && nombreBuscado.isNotEmpty) {
            try {
              impresora = impresoras.firstWhere(
                (p) => p.name == nombreBuscado,
              );
            } catch (e) {
              // Si no se encuentra la impresora configurada, usar la primera disponible
              impresora = impresoras.first;
            }
          } else {
            // Si no hay nombre configurado, usar la primera disponible
            impresora = impresoras.first;
          }
        }
      } catch (e) {
        impresora = null;
      }

      // Generar todos los documentos usando la función unificada
      // SIN mostrar correcciones (igual que la impresión original del cierre)
      final documentos = await ThermalPrintService.generarTodosLosDocumentos(
        cierre: _cierreActual,
        facturas: _facturas,
        boletasCredito: _boletasCredito,
        pagos: _pagos,
        transferencias: _transferencias,
        cheques: _cheques,
        depositos: _depositos,
        notasCredito: _notasCredito,
        nombreCaja: nombreCaja,
        correcciones: correcciones,
        tarjetas: tarjetas,
        donJose: _donJose,
        mostrarCorrecciones: false, // No mostrar correcciones en reimpresión
      );

      if (impresora != null) {
        // Imprimir cada documento generado
        for (int i = 0; i < documentos.length; i++) {
          final doc = documentos[i];
          String nombreDoc =
              'Cierre_Sesion${_cierreActual.numeroSesion}_Doc${i + 1}';

          final impreso = await Printing.directPrintPdf(
            printer: impresora,
            onLayout: (format) async => doc.save(),
            name: nombreDoc,
          );
          if (!impreso) {
            if (mounted) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Error al enviar a impresora'),
                  backgroundColor: Colors.red,
                ),
              );
            }
            return;
          }
        }

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Impreso en ${impresora.name}'),
            ),
          );
        }
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No se encontró impresora configurada'),
              backgroundColor: Colors.orange,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error al imprimir: $e'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _guardarPDF() async {
    try {
      // Cargar preferencias
      final rutaLocal = await PreferencesService.getRutaLocal();
      final rutaServidor = await PreferencesService.getRutaServidor();
      final nombreCaja = await PreferencesService.getNombreCaja();

      if (rutaLocal.isEmpty && rutaServidor.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                  'Por favor configure las rutas de guardado en Configuración'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }

      // Cargar correcciones y tarjetas
      final correcciones = await _db.getCorreccionesByCierre(_cierreActual.id!);
      final tarjetas = await _db.getTarjetasByCierre(_cierreActual.id!);

      // Combinar otros entrada y salida
      final otros = [..._otrosEntrada, ..._otrosSalida];

      // Guardar PDF
      final rutasGuardadas = await PdfService.generarYGuardarPdf(
        _cierreActual,
        _facturas,
        _boletasCredito,
        _pagos,
        _transferencias,
        _cheques,
        _depositos,
        _notasCredito,
        otros,
        _donJose,
        rutaLocal,
        rutaServidor,
        nombreCaja,
        correcciones,
        tarjetas,
      );

      if (mounted) {
        if (rutasGuardadas.isEmpty) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('No se pudo guardar el PDF: sin rutas configuradas'),
              backgroundColor: Colors.orange,
            ),
          );
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text(
                    'PDF guardado en ${rutasGuardadas.length} ubicación(es):\n${rutasGuardadas.join('\n')}')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text('Error al guardar PDF: $e'),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  Widget _buildDocumentoCard(String titulo, IconData icono, Color color,
      List<Widget> items, VoidCallback? onAgregar) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icono, color: color, size: 20),
            const SizedBox(width: 8),
            Semantics(
              header: true,
              child: Text(titulo,
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            const Spacer(),
            if (onAgregar != null)
              IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), 
                icon: Icon(Icons.add_circle, color: color),
                onPressed: onAgregar,
                tooltip: 'Agregar $titulo',
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text('No hay $titulo registrados',
                style: TextStyle(color: Colors.grey[600], fontSize: 14)),
          )
        else
          ...items,
        const SizedBox(height: 16),
      ],
    );
  }

}
