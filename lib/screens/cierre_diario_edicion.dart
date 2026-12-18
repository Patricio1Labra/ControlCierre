part of 'cierre_diario_screen.dart';

extension _CierreDiarioEdicion on _CierreDiarioScreenState {
  Future<void> _editarFactura(Factura factura) async {
    final numeroController = TextEditingController(text: factura.numero);
    final montoContadoController =
        TextEditingController(text: _numberFormat.format(factura.montoContado));
    final montoCreditoController =
        TextEditingController(text: _numberFormat.format(factura.montoCredito));

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        Future<void> guardar() async {
          final numero = numeroController.text.trim();
          if (numero.isEmpty) {
            _mostrarErrorDialogo(dialogContext, 'Ingrese el número');
            return;
          }
          if (numero != factura.numero &&
              _facturas.any((f) => f.numero == numero && f.id != factura.id)) {
            _mostrarErrorDialogo(
                dialogContext, 'El número de factura ya existe');
            return;
          }
          final montoContado = _monto(montoContadoController.text);
          final montoCredito = _monto(montoCreditoController.text);
          if (montoContado <= 0 && montoCredito <= 0) {
            _mostrarErrorDialogo(
                dialogContext, 'El monto debe ser mayor a 0');
            return;
          }

          final facturaActualizada = Factura(
            id: factura.id,
            cierreId: factura.cierreId,
            numero: numero,
            montoContado: montoContado,
            montoCredito: montoCredito,
            fecha: factura.fecha,
          );
          final anterior = _formatCurrency(factura.monto);
          final nuevo = _formatCurrency(montoContado + montoCredito);
          final tipo = (montoContado > 0 && montoCredito > 0)
              ? 'Factura Contado y Crédito'
              : (montoCredito > 0 ? 'Factura Crédito' : 'Factura Contado');
          await _aplicarAtomico(
            operacion: (db) => db.update(
              'facturas',
              facturaActualizada.toMap(),
              where: 'id = ?',
              whereArgs: [factura.id],
            ),
            descripcion:
                'Corrección $tipo #$numero: antes $anterior, ahora $nuevo',
            tipoDoc: tipo,
            numeroDoc: numero,
            campo: 'monto',
            valorAntes: anterior,
            valorNuevo: nuevo,
          );
          await _cargarDatos();
          if (dialogContext.mounted) Navigator.pop(dialogContext);
        }

        return AlertDialog(
          title: const Text('Editar Factura'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: numeroController,
                autofocus: true,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => guardar(),
                decoration: const InputDecoration(
                  labelText: 'Número',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: montoContadoController,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => guardar(),
                decoration: const InputDecoration(
                  labelText: 'Monto Contado',
                  border: OutlineInputBorder(),
                  prefixText: '\$ ',
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [PesoInputFormatter()],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: montoCreditoController,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => guardar(),
                decoration: const InputDecoration(
                  labelText: 'Monto Crédito',
                  border: OutlineInputBorder(),
                  prefixText: '\$ ',
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [PesoInputFormatter()],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: guardar,
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );
    montoContadoController.dispose();
    montoCreditoController.dispose();
    numeroController.dispose();
  }

  Future<void> _editarBoleta(BoletaCredito boleta) async {
    final rutController = TextEditingController(text: boleta.rut);
    final montoController =
        TextEditingController(text: _numberFormat.format(boleta.monto));

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        Future<void> guardar() async {
          final monto = _monto(montoController.text);
          if (monto <= 0) {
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
          final nuevoRut = sinRut ? '' : rutTexto;
          final boletaActualizada = BoletaCredito(
            id: boleta.id,
            cierreId: boleta.cierreId,
            rut: nuevoRut,
            monto: monto,
            fecha: boleta.fecha,
          );
          await _aplicarAtomico(
            operacion: (db) => db.update(
              'boletas_credito',
              boletaActualizada.toMap(),
              where: 'id = ?',
              whereArgs: [boleta.id],
            ),
            descripcion:
                'Corrección Boleta Crédito RUT ${boleta.rut} -> ${nuevoRut.isEmpty ? "(vacío)" : nuevoRut}: antes ${_formatCurrency(boleta.monto)}, ahora ${_formatCurrency(monto)}',
            tipoDoc: 'Boleta Crédito',
            numeroDoc: boleta.rut,
            campo: 'monto',
            valorAntes: _formatCurrency(boleta.monto),
            valorNuevo: _formatCurrency(monto),
          );
          await _cargarDatos();
          if (dialogContext.mounted) Navigator.pop(dialogContext);
        }

        return AlertDialog(
          title: const Text('Editar Boleta Crédito'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: rutController,
                autofocus: true,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => guardar(),
                decoration: const InputDecoration(
                  labelText: 'RUT Cliente',
                  border: OutlineInputBorder(),
                ),
                inputFormatters: [RutInputFormatter()],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: montoController,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => guardar(),
                decoration: const InputDecoration(
                  labelText: 'Monto',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [PesoInputFormatter()],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: guardar,
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );
    montoController.dispose();
    rutController.dispose();
  }

  Future<void> _editarPago(Pago pago) async {
    final rutController = TextEditingController(text: pago.rut);
    final montoController =
        TextEditingController(text: _numberFormat.format(pago.monto));

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        Future<void> guardar() async {
          final monto = _monto(montoController.text);
          if (monto <= 0) {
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
          final nuevoRut = sinRut ? '' : rutTexto;
          final pagoActualizado = Pago(
            id: pago.id,
            cierreId: pago.cierreId,
            rut: nuevoRut,
            monto: monto,
            fecha: pago.fecha,
          );
          await _aplicarAtomico(
            operacion: (db) => db.update(
              'pagos',
              pagoActualizado.toMap(),
              where: 'id = ?',
              whereArgs: [pago.id],
            ),
            descripcion:
                'Corrección Pago RUT ${pago.rut} -> ${nuevoRut.isEmpty ? "(vacío)" : nuevoRut}: antes ${_formatCurrency(pago.monto)}, ahora ${_formatCurrency(monto)}',
            tipoDoc: 'Pago',
            numeroDoc: pago.rut,
            campo: 'monto',
            valorAntes: _formatCurrency(pago.monto),
            valorNuevo: _formatCurrency(monto),
          );
          await _cargarDatos();
          if (dialogContext.mounted) Navigator.pop(dialogContext);
        }

        return AlertDialog(
          title: const Text('Editar Pago'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: rutController,
                autofocus: true,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => guardar(),
                decoration: const InputDecoration(
                  labelText: 'RUT Cliente',
                  border: OutlineInputBorder(),
                ),
                inputFormatters: [RutInputFormatter()],
              ),
              const SizedBox(height: 12),
              TextField(
                controller: montoController,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => guardar(),
                decoration: const InputDecoration(
                  labelText: 'Monto',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [PesoInputFormatter()],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: guardar,
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );
    montoController.dispose();
    rutController.dispose();
  }

  Future<void> _editarMovimiento(MovimientoSimple movimiento) async {
    final esTransferencia = movimiento.tipo == 'transferencia';
    final esDonJose = movimiento.tipo == 'don_jose';
    final esOtros = movimiento.tipo == 'otros_entrada' ||
        movimiento.tipo == 'otros_salida';
    final esDeposito = movimiento.tipo == 'deposito';
    String numeroInicial =
        movimiento.numero ?? (esTransferencia ? movimiento.rut : null) ?? '';
    if (esDonJose && numeroInicial.isNotEmpty) {
      final spaceIndex = numeroInicial.indexOf(' ');
      numeroInicial = spaceIndex != -1
          ? numeroInicial.substring(spaceIndex + 1)
          : numeroInicial;
    }
    final numeroController = TextEditingController(text: numeroInicial);
    final rutController = TextEditingController(text: movimiento.rut ?? '');
    final montoController =
        TextEditingController(text: _numberFormat.format(movimiento.monto));
    final horaController = TextEditingController(
        text: esDeposito ? (movimiento.horaDeposito ?? '') : '');

    await showDialog<void>(
      context: context,
      builder: (dialogContext) {
        Future<void> guardar() async {
          final monto = _monto(montoController.text);
          if (monto <= 0) {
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
          if (_tieneRut(movimiento.tipo) &&
              !sinRut &&
              !_validarRut(rutTexto)) {
            _mostrarErrorDialogo(dialogContext, 'RUT inválido');
            return;
          }

          final numeroTexto = numeroController.text.trim();
          if (movimiento.tipo == 'nota_credito' &&
              numeroTexto.isNotEmpty &&
              numeroTexto != movimiento.numero &&
              _notasCredito.any((nc) =>
                  nc.numero == numeroTexto && nc.id != movimiento.id)) {
            _mostrarErrorDialogo(
                dialogContext, 'El número de nota de crédito ya existe');
            return;
          }

          String numeroGuardado = numeroTexto;
          if (esDonJose) {
            final tipoDoc = movimiento.numero?.startsWith('Boleta') == true
                ? 'Boleta'
                : 'Factura';
            numeroGuardado =
                numeroGuardado.isEmpty ? tipoDoc : '$tipoDoc $numeroGuardado';
          }
          if (movimiento.tipo == 'don_jose' &&
              numeroGuardado.isNotEmpty &&
              numeroGuardado != movimiento.numero &&
              _donJose.any((d) =>
                  d.numero == numeroGuardado && d.id != movimiento.id)) {
            _mostrarErrorDialogo(
                dialogContext, 'El número de Don José ya existe');
            return;
          }

          final movimientoActualizado = MovimientoSimple(
            id: movimiento.id,
            cierreId: movimiento.cierreId,
            tipo: movimiento.tipo,
            numero: _tieneNumero(movimiento.tipo)
                ? (numeroGuardado.isEmpty ? null : numeroGuardado)
                : null,
            rut: _tieneRut(movimiento.tipo) ? (sinRut ? null : rutTexto) : null,
            monto: monto,
            fecha: movimiento.fecha,
            horaDeposito: esDeposito
                ? (horaController.text.trim().isEmpty
                    ? null
                    : horaController.text.trim())
                : movimiento.horaDeposito,
          );
          final identificador = movimiento.numero ?? movimiento.rut ?? '';
          await _aplicarAtomico(
            operacion: (db) => db.update(
              'movimientos_simples',
              movimientoActualizado.toMap(),
              where: 'id = ?',
              whereArgs: [movimiento.id],
            ),
            descripcion:
                'Corrección ${_getTituloMovimiento(movimiento.tipo)} ${identificador.isNotEmpty ? "$identificador: " : ""}antes ${_formatCurrency(movimiento.monto)}, ahora ${_formatCurrency(monto)}',
            tipoDoc: _getTituloMovimiento(movimiento.tipo),
            numeroDoc: identificador.isNotEmpty ? identificador : null,
            campo: 'monto',
            valorAntes: _formatCurrency(movimiento.monto),
            valorNuevo: _formatCurrency(monto),
          );
          await _cargarDatos();
          if (dialogContext.mounted) Navigator.pop(dialogContext);
        }

        String labelNumero = 'Número';
        if (movimiento.tipo == 'transferencia') {
          labelNumero = 'Número de Boleta o Factura';
        } else if (movimiento.tipo == 'don_jose') {
          labelNumero = 'Número de Boleta o Factura';
        } else if (esOtros) {
          labelNumero = 'Motivo';
        }

        return AlertDialog(
          title: Text('Editar ${_getTituloMovimiento(movimiento.tipo)}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_tieneNumero(movimiento.tipo))
                TextField(
                  controller: numeroController,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => guardar(),
                  decoration: InputDecoration(
                    labelText: labelNumero,
                    border: const OutlineInputBorder(),
                  ),
                  keyboardType:
                      esOtros ? TextInputType.text : TextInputType.number,
                  inputFormatters: esOtros
                      ? []
                      : [FilteringTextInputFormatter.digitsOnly],
                ),
              if (_tieneNumero(movimiento.tipo)) const SizedBox(height: 12),
              if (_tieneRut(movimiento.tipo))
                TextField(
                  controller: rutController,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => guardar(),
                  decoration: const InputDecoration(
                    labelText: 'RUT',
                    border: OutlineInputBorder(),
                  ),
                  inputFormatters: [RutInputFormatter()],
                ),
              if (_tieneRut(movimiento.tipo)) const SizedBox(height: 12),
              if (esDeposito)
                TextField(
                  controller: horaController,
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => guardar(),
                  decoration: const InputDecoration(
                    labelText: 'Hora (HH:mm)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.datetime,
                  inputFormatters: [
                    HoraInputFormatter(),
                    LengthLimitingTextInputFormatter(5),
                  ],
                ),
              if (esDeposito) const SizedBox(height: 12),
              TextField(
                controller: montoController,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => guardar(),
                decoration: const InputDecoration(
                  labelText: 'Monto',
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                inputFormatters: [PesoInputFormatter()],
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: guardar,
              child: const Text('Guardar'),
            ),
          ],
        );
      },
    );
    montoController.dispose();
    rutController.dispose();
    numeroController.dispose();
    horaController.dispose();
  }

  String _getTituloMovimiento(String tipo) {
    switch (tipo) {
      case 'transferencia':
        return 'Transferencia';
      case 'cheque':
        return 'Cheque';
      case 'deposito':
        return 'Depósito';
      case 'nota_credito':
        return 'Nota de Crédito';
      case 'don_jose':
        return 'Don José';
      case 'otros_entrada':
        return 'Otros (Ingreso)';
      case 'otros_salida':
        return 'Otros (Salida)';
      default:
        return tipo;
    }
  }

  bool _tieneNumero(String tipo) {
    return tipo == 'cheque' ||
        tipo == 'nota_credito' ||
        tipo == 'transferencia' ||
        tipo == 'otros_entrada' ||
        tipo == 'otros_salida' ||
        tipo == 'don_jose';
  }

  bool _tieneRut(String tipo) {
    return tipo == 'cheque';
  }

  Future<void> _eliminarFactura(int id) async {
    final confirmado =
        await _mostrarDialogoConfirmacion('¿Eliminar esta factura?');
    if (!confirmado) return;
    final encontrada = _facturas.where((f) => f.id == id).toList();
    if (encontrada.isNotEmpty) {
      final factura = encontrada.first;
      final tipo =
          factura.esCredito ? 'Factura Crédito' : 'Factura Contado';
      await _aplicarAtomico(
        operacion: (db) => db.delete(
          'facturas',
          where: 'id = ?',
          whereArgs: [id],
        ),
        descripcion:
            'Eliminada $tipo #${factura.numero} de ${_formatCurrency(factura.monto)}',
        tipoDoc: tipo,
        numeroDoc: factura.numero,
        campo: 'eliminado',
        valorAntes: _formatCurrency(factura.monto),
        valorNuevo: null,
      );
    }
    await _cargarDatos();
  }

  Future<void> _eliminarBoleta(int id) async {
    final confirmado =
        await _mostrarDialogoConfirmacion('¿Eliminar esta boleta de crédito?');
    if (!confirmado) return;
    final encontrada = _boletasCredito.where((b) => b.id == id).toList();
    if (encontrada.isNotEmpty) {
      final boleta = encontrada.first;
      await _aplicarAtomico(
        operacion: (db) => db.delete(
          'boletas_credito',
          where: 'id = ?',
          whereArgs: [id],
        ),
        descripcion:
            'Eliminada Boleta Crédito RUT ${boleta.rut} de ${_formatCurrency(boleta.monto)}',
        tipoDoc: 'Boleta Crédito',
        numeroDoc: boleta.rut.isEmpty ? null : boleta.rut,
        campo: 'eliminado',
        valorAntes: _formatCurrency(boleta.monto),
        valorNuevo: null,
      );
    }
    await _cargarDatos();
  }

  Future<void> _eliminarPago(int id) async {
    final confirmado =
        await _mostrarDialogoConfirmacion('¿Eliminar este pago?');
    if (!confirmado) return;
    final encontrado = _pagos.where((p) => p.id == id).toList();
    if (encontrado.isNotEmpty) {
      final pago = encontrado.first;
      await _aplicarAtomico(
        operacion: (db) => db.delete(
          'pagos',
          where: 'id = ?',
          whereArgs: [id],
        ),
        descripcion:
            'Eliminado Pago RUT ${pago.rut} de ${_formatCurrency(pago.monto)}',
        tipoDoc: 'Pago',
        numeroDoc: pago.rut.isEmpty ? null : pago.rut,
        campo: 'eliminado',
        valorAntes: _formatCurrency(pago.monto),
        valorNuevo: null,
      );
    }
    await _cargarDatos();
  }

  Future<void> _eliminarMovimiento(int id) async {
    final confirmado =
        await _mostrarDialogoConfirmacion('¿Eliminar este registro?');
    if (!confirmado) return;
    MovimientoSimple? movimiento;
    for (final lista in [
      _transferencias,
      _cheques,
      _depositos,
      _notasCredito,
      _otrosEntrada,
      _otrosSalida,
      _donJose,
    ]) {
      for (final item in lista) {
        if (item.id == id) {
          movimiento = item;
          break;
        }
      }
      if (movimiento != null) break;
    }
    if (movimiento != null) {
      final tipoNombre = _getTituloMovimiento(movimiento.tipo);
      final identificador = movimiento.numero ?? movimiento.rut ?? '';
      await _aplicarAtomico(
        operacion: (db) => db.delete(
          'movimientos_simples',
          where: 'id = ?',
          whereArgs: [id],
        ),
        descripcion:
            'Eliminado $tipoNombre ${identificador.isNotEmpty ? "$identificador " : ""}de ${_formatCurrency(movimiento.monto)}',
        tipoDoc: tipoNombre,
        numeroDoc: identificador.isNotEmpty ? identificador : null,
        campo: 'eliminado',
        valorAntes: _formatCurrency(movimiento.monto),
        valorNuevo: null,
      );
    }
    await _cargarDatos();
  }

  Future<bool> _mostrarDialogoConfirmacion(String mensaje) async {
    final resultado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmar'),
        content: Text(mensaje),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );

    return resultado ?? false;
  }
}
