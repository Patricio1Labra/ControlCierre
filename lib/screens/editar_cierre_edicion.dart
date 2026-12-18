part of 'editar_cierre_screen.dart';

extension _EditarCierreEdicion on _EditarCierreScreenState {
  Future<void> _editarFactura(Factura factura) async {
    final montoContadoController =
        TextEditingController(text: _numberFormat.format(factura.montoContado));
    final montoCreditoController =
        TextEditingController(text: _numberFormat.format(factura.montoCredito));

    void guardar(BuildContext dialogContext) {
      final nc = _monto(montoContadoController.text);
      final cr = _monto(montoCreditoController.text);
      if (nc + cr <= 0) {
        _mostrarErrorDialogo(
            dialogContext, 'El monto debe ser mayor a 0');
        return;
      }
      Navigator.pop(dialogContext, {'contado': nc, 'credito': cr});
    }

    final resultado = await showDialog<Map<String, double>?>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Editar Factura ${factura.numero}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: montoContadoController,
              autofocus: true,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => guardar(context),
              decoration: const InputDecoration(
                  labelText: 'Monto Contado', prefixText: '\$'),
              keyboardType: TextInputType.number,
              inputFormatters: [PesoInputFormatter()],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: montoCreditoController,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => guardar(context),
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
            onPressed: () => guardar(context),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    montoContadoController.dispose();
    montoCreditoController.dispose();

    if (resultado != null) {
      final nuevoContado = resultado['contado']!;
      final nuevoCredito = resultado['credito']!;
      if (nuevoContado != factura.montoContado ||
          nuevoCredito != factura.montoCredito) {
        final anterior = _formatCurrency(factura.monto);
        final nuevaFactura = Factura(
          id: factura.id,
          cierreId: factura.cierreId,
          numero: factura.numero,
          montoContado: nuevoContado,
          montoCredito: nuevoCredito,
          fecha: factura.fecha,
        );

        final nuevo = _formatCurrency(nuevoContado + nuevoCredito);
        final tipo = (nuevoContado > 0 && nuevoCredito > 0)
            ? 'Factura Contado y Crédito'
            : (nuevoCredito > 0 ? 'Factura Crédito' : 'Factura Contado');
        await _aplicarAtomico(
          operacion: (db) => db.update(
            'facturas',
            nuevaFactura.toMap(),
            where: 'id = ?',
            whereArgs: [factura.id],
          ),
          descripcion:
              'Corrección $tipo #${factura.numero}: antes $anterior, ahora $nuevo',
          tipoDoc: tipo,
          numeroDoc: factura.numero,
          campo: 'monto',
          valorAntes: anterior,
          valorNuevo: nuevo,
        );
        await _cargarDatos();
      }
    }
  }

  Future<void> _eliminarFactura(Factura factura) async {
    if (await _confirmarEliminacion('factura ${factura.numero}')) {
      final tipo = factura.esCredito ? 'Factura Crédito' : 'Factura Contado';
      await _aplicarAtomico(
        operacion: (db) => db.delete(
          'facturas',
          where: 'id = ?',
          whereArgs: [factura.id],
        ),
        descripcion:
            'Eliminada $tipo #${factura.numero} de ${_formatCurrency(factura.monto)}',
        tipoDoc: tipo,
        numeroDoc: factura.numero,
        campo: 'eliminado',
        valorAntes: _formatCurrency(factura.monto),
        valorNuevo: null,
      );
      await _cargarDatos();
    }
  }

  // BOLETAS CRÉDITO
  Future<void> _editarBoletaCredito(BoletaCredito boleta) async {
    final montoController =
        TextEditingController(text: _numberFormat.format(boleta.monto));
    final rutController = TextEditingController(text: boleta.rut);

    void guardar(BuildContext dialogContext) {
      final nuevoMonto = _monto(montoController.text);
      if (nuevoMonto <= 0) {
        _mostrarErrorDialogo(
            dialogContext, 'El monto debe ser mayor a 0');
        return;
      }
      final rutTexto = rutController.text.trim();
      final sinRut = rutTexto.isEmpty || rutTexto == 'N/A';
      if (!sinRut && !_validarRut(rutTexto)) {
        _mostrarErrorDialogo(dialogContext, 'RUT inválido');
        return;
      }
      Navigator.pop(dialogContext, {
        'monto': nuevoMonto,
        'rut': sinRut ? '' : rutTexto,
      });
    }

    final resultado = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar Boleta Crédito'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: rutController,
              decoration: const InputDecoration(
                labelText: 'RUT',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => guardar(context),
              inputFormatters: [RutInputFormatter()],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: montoController,
              decoration:
                  const InputDecoration(labelText: 'Monto', prefixText: '\$'),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => guardar(context),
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
            onPressed: () => guardar(context),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    montoController.dispose();
    rutController.dispose();

    if (resultado != null) {
      final nuevoMonto = resultado['monto'] as double;
      final nuevoRut = resultado['rut'] as String;

      if (nuevoMonto != boleta.monto || nuevoRut != boleta.rut) {
        final nuevaBoleta = BoletaCredito(
          id: boleta.id,
          cierreId: boleta.cierreId,
          rut: nuevoRut,
          monto: nuevoMonto,
          fecha: boleta.fecha,
        );
        await _aplicarAtomico(
          operacion: (db) => db.update(
            'boletas_credito',
            nuevaBoleta.toMap(),
            where: 'id = ?',
            whereArgs: [boleta.id],
          ),
          descripcion:
              'Corrección Boleta Crédito RUT ${boleta.rut} -> ${nuevoRut.isEmpty ? "(vacío)" : nuevoRut}: antes ${_formatCurrency(boleta.monto)}, ahora ${_formatCurrency(nuevoMonto)}',
          tipoDoc: 'Boleta Crédito',
          numeroDoc: boleta.rut,
          campo: 'monto',
          valorAntes: _formatCurrency(boleta.monto),
          valorNuevo: _formatCurrency(nuevoMonto),
        );
        await _cargarDatos();
      }
    }
  }

  Future<void> _eliminarBoletaCredito(BoletaCredito boleta) async {
    if (await _confirmarEliminacion('boleta crédito RUT ${boleta.rut}')) {
      await _aplicarAtomico(
        operacion: (db) => db.delete(
          'boletas_credito',
          where: 'id = ?',
          whereArgs: [boleta.id],
        ),
        descripcion:
            'Eliminada Boleta Crédito RUT ${boleta.rut} de ${_formatCurrency(boleta.monto)}',
        tipoDoc: 'Boleta Crédito',
        numeroDoc: boleta.rut,
        campo: 'eliminado',
        valorAntes: _formatCurrency(boleta.monto),
        valorNuevo: null,
      );
      await _cargarDatos();
    }
  }

  // PAGOS
  Future<void> _editarPago(Pago pago) async {
    final montoController =
        TextEditingController(text: _numberFormat.format(pago.monto));
    final rutController = TextEditingController(text: pago.rut);

    void guardar(BuildContext dialogContext) {
      final nuevoMonto = _monto(montoController.text);
      if (nuevoMonto <= 0) {
        _mostrarErrorDialogo(
            dialogContext, 'El monto debe ser mayor a 0');
        return;
      }
      final rutTexto = rutController.text.trim();
      final sinRut = rutTexto.isEmpty || rutTexto == 'N/A';
      if (!sinRut && !_validarRut(rutTexto)) {
        _mostrarErrorDialogo(dialogContext, 'RUT inválido');
        return;
      }
      Navigator.pop(dialogContext, {
        'monto': nuevoMonto,
        'rut': sinRut ? '' : rutTexto,
      });
    }

    final resultado = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar Pago'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: rutController,
              decoration: const InputDecoration(
                labelText: 'RUT',
                border: OutlineInputBorder(),
              ),
              autofocus: true,
              textInputAction: TextInputAction.next,
              onSubmitted: (_) => guardar(context),
              inputFormatters: [RutInputFormatter()],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: montoController,
              decoration:
                  const InputDecoration(labelText: 'Monto', prefixText: '\$'),
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => guardar(context),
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
            onPressed: () => guardar(context),
            child: const Text('Guardar'),
          ),
        ],
      ),
    );

    montoController.dispose();
    rutController.dispose();

    if (resultado != null) {
      final nuevoMonto = resultado['monto'] as double;
      final nuevoRut = resultado['rut'] as String;

      if (nuevoMonto != pago.monto || nuevoRut != pago.rut) {
        final nuevoPago = Pago(
          id: pago.id,
          cierreId: pago.cierreId,
          rut: nuevoRut,
          monto: nuevoMonto,
          fecha: pago.fecha,
        );
        await _aplicarAtomico(
          operacion: (db) => db.update(
            'pagos',
            nuevoPago.toMap(),
            where: 'id = ?',
            whereArgs: [pago.id],
          ),
          descripcion:
              'Corrección Pago RUT ${pago.rut} -> ${nuevoRut.isEmpty ? "(vacío)" : nuevoRut}: antes ${_formatCurrency(pago.monto)}, ahora ${_formatCurrency(nuevoMonto)}',
          tipoDoc: 'Pago',
          numeroDoc: pago.rut,
          campo: 'monto',
          valorAntes: _formatCurrency(pago.monto),
          valorNuevo: _formatCurrency(nuevoMonto),
        );
        await _cargarDatos();
      }
    }
  }

  Future<void> _eliminarPago(Pago pago) async {
    if (await _confirmarEliminacion('pago RUT ${pago.rut}')) {
      await _aplicarAtomico(
        operacion: (db) => db.delete(
          'pagos',
          where: 'id = ?',
          whereArgs: [pago.id],
        ),
        descripcion:
            'Eliminado Pago RUT ${pago.rut} de ${_formatCurrency(pago.monto)}',
        tipoDoc: 'Pago',
        numeroDoc: pago.rut,
        campo: 'eliminado',
        valorAntes: _formatCurrency(pago.monto),
        valorNuevo: null,
      );
      await _cargarDatos();
    }
  }

  // MOVIMIENTOS SIMPLES (Transferencias, Cheques, Depósitos, Notas Crédito, Otros)
  Future<void> _editarMovimiento(
      MovimientoSimple mov, String tipoNombre) async {
    final montoController =
        TextEditingController(text: _numberFormat.format(mov.monto));
    final esTransferencia = mov.tipo == 'transferencia';
    final esCheque = mov.tipo == 'cheque';
    final esOtros = mov.tipo == 'otros_entrada' || mov.tipo == 'otros_salida';
    final esDonJose = mov.tipo == 'don_jose';
    String numeroInicial =
        mov.numero ?? (esTransferencia ? mov.rut : null) ?? '';
    if (esDonJose && numeroInicial.isNotEmpty) {
      final spaceIndex = numeroInicial.indexOf(' ');
      numeroInicial = spaceIndex != -1
          ? numeroInicial.substring(spaceIndex + 1)
          : numeroInicial;
    }
    final numeroController = TextEditingController(
        text: esTransferencia
            ? numeroInicial
            : (esOtros || esDonJose
                ? numeroInicial
                : (esCheque ? mov.numero ?? '' : '')));

    final rutController =
        TextEditingController(text: esCheque ? mov.rut ?? '' : '');

    final esDeposito = mov.tipo == 'deposito';
    final horaController =
        TextEditingController(text: esDeposito ? (mov.horaDeposito ?? '') : '');

    bool donJoseEsBoleta = mov.numero?.startsWith('Boleta') == true;

    void guardar(BuildContext dialogContext) {
      final nuevoMonto = _monto(montoController.text);
      if (nuevoMonto <= 0) {
        _mostrarErrorDialogo(
            dialogContext, 'El monto debe ser mayor a 0');
        return;
      }
      if (esDeposito && !_validarHora(horaController.text.trim())) {
        _mostrarErrorDialogo(dialogContext, 'Hora inválida (use HH:mm)');
        return;
      }
      if (esOtros && numeroController.text.trim().isEmpty) {
        _mostrarErrorDialogo(dialogContext, 'Ingrese el motivo');
        return;
      }
      final rutTexto = rutController.text.trim();
      final sinRut = rutTexto.isEmpty || rutTexto == 'N/A';
      if (esCheque && !sinRut && !_validarRut(rutTexto)) {
        _mostrarErrorDialogo(dialogContext, 'RUT inválido');
        return;
      }

      final numeroTexto = numeroController.text.trim();
      if (mov.tipo == 'nota_credito' &&
          numeroTexto.isNotEmpty &&
          numeroTexto != mov.numero &&
          _notasCredito.any(
              (nc) => nc.numero == numeroTexto && nc.id != mov.id)) {
        _mostrarErrorDialogo(
            dialogContext, 'El número de nota de crédito ya existe');
        return;
      }

      String? numeroGuardado;
      if (esOtros || esDonJose) {
        if (esDonJose) {
          final tipoDoc = donJoseEsBoleta ? 'Boleta' : 'Factura';
          numeroGuardado = numeroTexto.isEmpty
              ? tipoDoc
              : '$tipoDoc $numeroTexto';
        } else {
          numeroGuardado = numeroTexto;
        }
      } else if (esTransferencia) {
        numeroGuardado = numeroTexto.isEmpty ? null : numeroTexto;
      } else if (esCheque) {
        numeroGuardado = numeroTexto.isEmpty ? null : numeroTexto;
      } else {
        numeroGuardado = mov.numero;
      }
      if (esDonJose &&
          numeroGuardado != null &&
          numeroGuardado != mov.numero &&
          _donJose.any(
              (d) => d.numero == numeroGuardado && d.id != mov.id)) {
        _mostrarErrorDialogo(
            dialogContext, 'El número de Don José ya existe');
        return;
      }

      Navigator.pop(dialogContext, {
        'monto': nuevoMonto,
        'rut': esTransferencia
            ? null
            : (esCheque ? (sinRut ? null : rutTexto) : mov.rut),
        'numero': numeroGuardado,
        'hora': esDeposito ? horaController.text.trim() : null,
      });
    }

    final resultado = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) => AlertDialog(
          title: Builder(builder: (context) {
            String? displayNumero;
            if (mov.tipo == 'transferencia') {
              displayNumero = mov.rut;
            } else if (mov.tipo == 'don_jose') {
              displayNumero = mov.numero;
            } else if (mov.numero != null && mov.numero!.isNotEmpty) {
              displayNumero = mov.numero;
            }
            return Text(
                'Editar $tipoNombre${displayNumero != null && displayNumero.isNotEmpty ? "\n$displayNumero" : ""}');
          }),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (esTransferencia)
                TextField(
                  controller: numeroController,
                  decoration: const InputDecoration(
                    labelText: 'Número de Boleta o Factura',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => guardar(context),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
              if (esTransferencia) const SizedBox(height: 12),
              if (esCheque) ...[
                TextField(
                  controller: numeroController,
                  decoration: const InputDecoration(
                    labelText: 'Número de Cheque',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => guardar(context),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: rutController,
                  decoration: const InputDecoration(
                    labelText: 'RUT',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => guardar(context),
                  inputFormatters: [RutInputFormatter()],
                ),
              ],
              if (esCheque) const SizedBox(height: 12),
              if (esDonJose) ...[
                Row(
                  children: [
                    Text(donJoseEsBoleta ? 'Boleta' : 'Factura',
                        style: const TextStyle(fontSize: 14)),
                    const SizedBox(width: 8),
                    Transform.scale(
                      scale: 0.8,
                      child: Switch(
                        value: donJoseEsBoleta,
                        onChanged: (value) {
                          setStateDialog(() {
                            donJoseEsBoleta = value;
                          });
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: numeroController,
                  decoration: const InputDecoration(
                    labelText: 'Número',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => guardar(context),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                ),
                const SizedBox(height: 12),
              ],
              if (esOtros)
                TextField(
                  controller: numeroController,
                  decoration: const InputDecoration(
                    labelText: 'Motivo',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => guardar(context),
                  keyboardType: TextInputType.text,
                ),
              if (esOtros) const SizedBox(height: 12),
              if (esDeposito)
                TextField(
                  controller: horaController,
                  decoration: const InputDecoration(
                    labelText: 'Hora (HH:mm)',
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.datetime,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => guardar(context),
                  inputFormatters: [
                    HoraInputFormatter(),
                    LengthLimitingTextInputFormatter(5),
                  ],
                ),
              if (esDeposito) const SizedBox(height: 12),
              TextField(
                controller: montoController,
                decoration:
                    const InputDecoration(labelText: 'Monto', prefixText: '\$'),
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => guardar(context),
                inputFormatters: [PesoInputFormatter()],
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar')),
            TextButton(
              onPressed: () => guardar(context),
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );

    if (resultado != null) {
      final nuevoMonto = resultado['monto'] as double;
      final nuevoRut = resultado['rut'] as String?;
      final nuevoNumero = resultado['numero'] as String?;
      final nuevaHora = resultado['hora'] as String?;

      if (nuevoMonto != mov.monto ||
          nuevoRut != mov.rut ||
          nuevoNumero != mov.numero ||
          nuevaHora != mov.horaDeposito) {
        final nuevoMovimiento = MovimientoSimple(
          id: mov.id,
          cierreId: mov.cierreId,
          tipo: mov.tipo,
          numero: nuevoNumero,
          rut: nuevoRut,
          monto: nuevoMonto,
          fecha: mov.fecha,
          horaDeposito: esDeposito ? nuevaHora : mov.horaDeposito,
        );
        final identificador = mov.numero ?? mov.rut ?? '';
        await _aplicarAtomico(
          operacion: (db) => db.update(
            'movimientos_simples',
            nuevoMovimiento.toMap(),
            where: 'id = ?',
            whereArgs: [mov.id],
          ),
          descripcion:
              'Corrección $tipoNombre ${identificador.isNotEmpty ? "$identificador: " : ""}antes ${_formatCurrency(mov.monto)}, ahora ${_formatCurrency(nuevoMonto)}',
          tipoDoc: tipoNombre,
          numeroDoc: identificador.isNotEmpty ? identificador : null,
          campo: 'monto',
          valorAntes: _formatCurrency(mov.monto),
          valorNuevo: _formatCurrency(nuevoMonto),
        );
        await _cargarDatos();
      }
    }
    montoController.dispose();
    numeroController.dispose();
    rutController.dispose();
    horaController.dispose();
  }

  Future<void> _eliminarMovimiento(
      MovimientoSimple mov, String tipoNombre) async {
    final identificador = mov.numero ?? mov.rut ?? '';
    if (await _confirmarEliminacion(
        '$tipoNombre ${identificador.isNotEmpty ? identificador : ""}')) {
      await _aplicarAtomico(
        operacion: (db) => db.delete(
          'movimientos_simples',
          where: 'id = ?',
          whereArgs: [mov.id],
        ),
        descripcion:
            'Eliminado $tipoNombre ${identificador.isNotEmpty ? "$identificador " : ""}de ${_formatCurrency(mov.monto)}',
        tipoDoc: tipoNombre,
        numeroDoc: identificador.isNotEmpty ? identificador : null,
        campo: 'eliminado',
        valorAntes: _formatCurrency(mov.monto),
        valorNuevo: null,
      );
      await _cargarDatos();
    }
  }

  Future<bool> _confirmarEliminacion(String item) async {
    final confirmado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar eliminación'),
        content: Text('¿Eliminar $item?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancelar')),
          TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Eliminar')),
        ],
      ),
    );
    return confirmado == true;
  }

}
