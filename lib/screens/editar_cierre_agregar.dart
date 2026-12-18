part of 'editar_cierre_screen.dart';

extension _EditarCierreAgregar on _EditarCierreScreenState {
  // MÉTODOS PARA AGREGAR NUEVOS DOCUMENTOS
  Future<void> _agregarFactura() async {
    final numeroController = TextEditingController();
    final montoContadoController = TextEditingController();
    final montoCreditoController = TextEditingController();

    final resultado = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Agregar Factura'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: numeroController,
                decoration:
                    const InputDecoration(labelText: 'Número de Factura'),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: montoContadoController,
                decoration: const InputDecoration(
                    labelText: 'Monto Contado', prefixText: '\$'),
                keyboardType: TextInputType.number,
                inputFormatters: [PesoInputFormatter()],
              ),
              const SizedBox(height: 16),
              TextField(
                controller: montoCreditoController,
                decoration: const InputDecoration(
                    labelText: 'Monto Crédito', prefixText: '\$'),
                keyboardType: TextInputType.number,
                inputFormatters: [PesoInputFormatter()],
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar')),
            TextButton(
              onPressed: () {
                final numero = numeroController.text;
                final nc = double.tryParse(montoContadoController.text
                        .replaceAll('.', '')
                        .replaceAll(',', '')) ??
                    0;
                final cr = double.tryParse(montoCreditoController.text
                        .replaceAll('.', '')
                        .replaceAll(',', '')) ??
                    0;
                if (numero.isNotEmpty && (nc + cr) > 0) {
                  Navigator.pop(context, {
                    'numero': numero,
                    'montoContado': nc,
                    'montoCredito': cr,
                  });
                }
              },
              child: const Text('Agregar'),
            ),
          ],
        ),
      ),
    );

    numeroController.dispose();
    montoContadoController.dispose();
    montoCreditoController.dispose();

    if (resultado != null) {
      final nc = resultado['montoContado'] as double;
      final cr = resultado['montoCredito'] as double;
      final total = nc + cr;
      final nuevaFactura = Factura(
        cierreId: _cierreActual.id!,
        numero: resultado['numero'] as String,
        montoContado: nc,
        montoCredito: cr,
        fecha: DateTime.now(),
      );
      final tipo = nc > 0 && cr > 0
          ? 'Factura Contado y Crédito'
          : (cr > 0 ? 'Factura Crédito' : 'Factura Contado');
      await _aplicarAtomico(
        operacion: (db) => db.insert('facturas', nuevaFactura.toMap()),
        descripcion:
            'Agregada $tipo #${resultado['numero']} de ${_formatCurrency(total)}',
        tipoDoc: tipo,
        numeroDoc: resultado['numero'] as String,
        campo: 'agregado',
        valorAntes: null,
        valorNuevo: _formatCurrency(total),
      );
      await _cargarDatos();
    }
  }

  Future<void> _agregarBoletaCredito() async {
    final rutController = TextEditingController();
    final montoController = TextEditingController();

    final resultado = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Agregar Boleta Crédito'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: rutController,
              decoration: const InputDecoration(labelText: 'RUT'),
              inputFormatters: [RutInputFormatter()],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: montoController,
              decoration:
                  const InputDecoration(labelText: 'Monto', prefixText: '\$'),
              keyboardType: TextInputType.number,
              inputFormatters: [PesoInputFormatter()],
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')),
          TextButton(
            onPressed: () {
              final rut = rutController.text.trim();
              final texto =
                  montoController.text.replaceAll('.', '').replaceAll(',', '');
              final monto = double.tryParse(texto);
              if (!_validarRut(rut)) {
                _mostrarErrorDialogo(context, 'RUT inválido');
                return;
              }
              if (rut.isNotEmpty && monto != null && monto > 0) {
                Navigator.pop(context, {'rut': rut, 'monto': monto});
              }
            },
            child: const Text('Agregar'),
          ),
        ],
      ),
    );

    rutController.dispose();
    montoController.dispose();

    if (resultado != null) {
      final nuevaBoleta = BoletaCredito(
        cierreId: _cierreActual.id!,
        rut: resultado['rut'],
        monto: resultado['monto'],
        fecha: DateTime.now(),
      );
      await _aplicarAtomico(
        operacion: (db) =>
            db.insert('boletas_credito', nuevaBoleta.toMap()),
        descripcion:
            'Agregada Boleta Crédito RUT ${resultado['rut']} de ${_formatCurrency(resultado['monto'])}',
        tipoDoc: 'Boleta Crédito',
        numeroDoc: resultado['rut'],
        campo: 'agregado',
        valorAntes: null,
        valorNuevo: _formatCurrency(resultado['monto']),
      );
      await _cargarDatos();
    }
  }

  Future<void> _agregarPago() async {
    final rutController = TextEditingController();
    final montoController = TextEditingController();

    final resultado = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Agregar Pago'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: rutController,
              decoration: const InputDecoration(labelText: 'RUT'),
              inputFormatters: [RutInputFormatter()],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: montoController,
              decoration:
                  const InputDecoration(labelText: 'Monto', prefixText: '\$'),
              keyboardType: TextInputType.number,
              inputFormatters: [PesoInputFormatter()],
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')),
          TextButton(
            onPressed: () {
              final rut = rutController.text.trim();
              final texto =
                  montoController.text.replaceAll('.', '').replaceAll(',', '');
              final monto = double.tryParse(texto);
              if (!_validarRut(rut)) {
                _mostrarErrorDialogo(context, 'RUT inválido');
                return;
              }
              if (rut.isNotEmpty && monto != null && monto > 0) {
                Navigator.pop(context, {'rut': rut, 'monto': monto});
              }
            },
            child: const Text('Agregar'),
          ),
        ],
      ),
    );

    rutController.dispose();
    montoController.dispose();

    if (resultado != null) {
      final nuevoPago = Pago(
        cierreId: _cierreActual.id!,
        rut: resultado['rut'],
        monto: resultado['monto'],
        fecha: DateTime.now(),
      );
      await _aplicarAtomico(
        operacion: (db) => db.insert('pagos', nuevoPago.toMap()),
        descripcion:
            'Agregado Pago RUT ${resultado['rut']} de ${_formatCurrency(resultado['monto'])}',
        tipoDoc: 'Pago',
        numeroDoc: resultado['rut'],
        campo: 'agregado',
        valorAntes: null,
        valorNuevo: _formatCurrency(resultado['monto']),
      );
      await _cargarDatos();
    }
  }

  Future<void> _agregarMovimiento(String tipo, String tipoNombre) async {
    final montoController = TextEditingController();
    final numeroController = TextEditingController();
    final rutController = TextEditingController();

    final resultado = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Agregar $tipoNombre'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (tipo == 'cheque' ||
                tipo == 'nota_credito' ||
                tipo == 'transferencia')
              TextField(
                controller: numeroController,
                decoration: InputDecoration(
                    labelText: tipo == 'cheque'
                        ? 'Número de Cheque (opcional)'
                        : tipo == 'transferencia'
                            ? 'Número de Boleta o Factura (opcional)'
                            : 'Número de Nota (opcional)'),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
            if (tipo == 'cheque') ...[
              const SizedBox(height: 16),
              TextField(
                controller: rutController,
                decoration: const InputDecoration(labelText: 'RUT (opcional)'),
                inputFormatters: [RutInputFormatter()],
              ),
            ],
            if (tipo == 'otros_entrada' || tipo == 'otros_salida')
              TextField(
                controller: numeroController,
                decoration: const InputDecoration(labelText: 'Motivo'),
                textCapitalization: TextCapitalization.sentences,
              ),
            if (tipo == 'otros_entrada' || tipo == 'otros_salida')
              const SizedBox(height: 16),
            const SizedBox(height: 16),
            TextField(
              controller: montoController,
              decoration:
                  const InputDecoration(labelText: 'Monto', prefixText: '\$'),
              keyboardType: TextInputType.number,
              inputFormatters: [PesoInputFormatter()],
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancelar')),
          TextButton(
            onPressed: () {
              final texto =
                  montoController.text.replaceAll('.', '').replaceAll(',', '');
              final monto = double.tryParse(texto);
              final rutTexto = rutController.text.trim();
              if (rutTexto.isNotEmpty &&
                  rutTexto != 'N/A' &&
                  !_validarRut(rutTexto)) {
                _mostrarErrorDialogo(context, 'RUT inválido');
                return;
              }
              if (monto != null && monto > 0) {
                Navigator.pop(context, {
                  'monto': monto,
                  'numero': numeroController.text.trim(),
                  'rut': rutTexto,
                });
              }
            },
            child: const Text('Agregar'),
          ),
        ],
      ),
    );

    montoController.dispose();
    numeroController.dispose();
    rutController.dispose();

    if (resultado != null) {
      final nuevoMovimiento = MovimientoSimple(
        cierreId: _cierreActual.id!,
        tipo: tipo,
        monto: resultado['monto'],
        numero: resultado['numero'].isNotEmpty ? resultado['numero'] : null,
        rut: resultado['rut'].isNotEmpty ? resultado['rut'] : null,
        fecha: DateTime.now(),
      );
      final identificador =
          resultado['numero'].isNotEmpty ? resultado['numero'] : '';
      await _aplicarAtomico(
        operacion: (db) =>
            db.insert('movimientos_simples', nuevoMovimiento.toMap()),
        descripcion:
            'Agregado $tipoNombre ${identificador.isNotEmpty ? "#$identificador " : ""}de ${_formatCurrency(resultado['monto'])}',
        tipoDoc: tipoNombre,
        numeroDoc: identificador.isNotEmpty ? identificador : null,
        campo: 'agregado',
        valorAntes: null,
        valorNuevo: _formatCurrency(resultado['monto']),
      );
      await _cargarDatos();
    }
  }

}
