part of 'cierre_diario_screen.dart';

extension _CierreDiarioEdicion on _CierreDiarioScreenState {
  Future<void> _editarFactura(Factura factura) async {
    final numeroController = TextEditingController(text: factura.numero);

    final montoContadoController =
        TextEditingController(text: _numberFormat.format(factura.montoContado));
    final montoCreditoController =
        TextEditingController(text: _numberFormat.format(factura.montoCredito));

    await showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setStateDialog) {
          return AlertDialog(
            title: const Text('Editar Factura'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: numeroController,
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
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancelar'),
              ),
              ElevatedButton(
                onPressed: () async {
                  if (numeroController.text.isNotEmpty &&
                      (montoContadoController.text.isNotEmpty ||
                          montoCreditoController.text.isNotEmpty)) {
                    // Verificar duplicados solo si cambió el número

                    if (numeroController.text != factura.numero) {
                      final numeroExiste = _facturas.any((f) =>
                          f.numero == numeroController.text &&
                          f.id != factura.id);

                      if (numeroExiste) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('El número de factura ya existe'),
                            backgroundColor: Colors.red,
                            duration: Duration(seconds: 2),
                          ),
                        );

                        return;
                      }
                    }

                    final montoContado = _monto(montoContadoController.text);
                    final montoCredito = _monto(montoCreditoController.text);
                    if (montoContado <= 0 && montoCredito <= 0) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('El monto debe ser mayor a 0'),
                          backgroundColor: Colors.red,
                          duration: Duration(seconds: 2),
                        ),
                      );
                      return;
                    }

                    final facturaActualizada = Factura(
                      id: factura.id,
                      cierreId: factura.cierreId,
                      numero: numeroController.text,
                      montoContado: montoContado,
                      montoCredito: montoCredito,
                      fecha: factura.fecha,
                    );

                    await _db.updateFactura(facturaActualizada);

                    await _cargarDatos();

                    if (context.mounted) Navigator.pop(context);
                  }
                },
                child: const Text('Guardar'),
              ),
            ],
          );
        },
      ),
    );
    montoContadoController.dispose();
    montoCreditoController.dispose();
    numeroController.dispose();
  }

  Future<void> _editarBoleta(BoletaCredito boleta) async {
    final rutController = TextEditingController(text: boleta.rut);

    final montoController =
        TextEditingController(text: _numberFormat.format(boleta.monto));

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar Boleta Crédito'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: rutController,
              decoration: const InputDecoration(
                labelText: 'RUT Cliente',
                border: OutlineInputBorder(),
              ),
              inputFormatters: [RutInputFormatter()],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: montoController,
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
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (montoController.text.isNotEmpty) {
                final monto = _monto(montoController.text);
                if (monto <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('El monto debe ser mayor a 0'),
                      backgroundColor: Colors.red,
                      duration: Duration(seconds: 2),
                    ),
                  );
                  return;
                }
                final rutTexto = rutController.text.trim();
                final sinRut = rutTexto.isEmpty || rutTexto == 'N/A';
                if (!sinRut && !_validarRut(rutTexto)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('RUT inválido'),
                      backgroundColor: Colors.red,
                      duration: Duration(seconds: 2),
                    ),
                  );

                  return;
                }

                final boletaActualizada = BoletaCredito(
                  id: boleta.id,
                  cierreId: boleta.cierreId,
                  rut: sinRut ? 'N/A' : rutTexto,
                  monto: monto,
                  fecha: boleta.fecha,
                );

                await _db.updateBoletaCredito(boletaActualizada);

                await _cargarDatos();

                if (context.mounted) Navigator.pop(context);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    montoController.dispose();
    rutController.dispose();
  }

  Future<void> _editarPago(Pago pago) async {
    final rutController = TextEditingController(text: pago.rut);

    final montoController =
        TextEditingController(text: _numberFormat.format(pago.monto));

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Editar Pago'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: rutController,
              decoration: const InputDecoration(
                labelText: 'RUT Cliente',
                border: OutlineInputBorder(),
              ),
              inputFormatters: [RutInputFormatter()],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: montoController,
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
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (montoController.text.isNotEmpty) {
                final monto = _monto(montoController.text);
                if (monto <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('El monto debe ser mayor a 0'),
                      backgroundColor: Colors.red,
                      duration: Duration(seconds: 2),
                    ),
                  );
                  return;
                }
                final rutTexto = rutController.text.trim();
                final sinRut = rutTexto.isEmpty || rutTexto == 'N/A';
                if (!sinRut && !_validarRut(rutTexto)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('RUT inválido'),
                      backgroundColor: Colors.red,
                      duration: Duration(seconds: 2),
                    ),
                  );

                  return;
                }

                final pagoActualizado = Pago(
                  id: pago.id,
                  cierreId: pago.cierreId,
                  rut: sinRut ? 'N/A' : rutTexto,
                  monto: monto,
                  fecha: pago.fecha,
                );

                await _db.updatePago(pagoActualizado);

                await _cargarDatos();

                if (context.mounted) Navigator.pop(context);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    montoController.dispose();
    rutController.dispose();
  }

  Future<void> _editarMovimiento(MovimientoSimple movimiento) async {
    final esTransferencia = movimiento.tipo == 'transferencia';
    final esDonJose = movimiento.tipo == 'don_jose';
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

    final esDeposito = movimiento.tipo == 'deposito';
    final horaController = TextEditingController(
        text: esDeposito ? (movimiento.horaDeposito ?? '') : '');

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Editar ${_getTituloMovimiento(movimiento.tipo)}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (_tieneNumero(movimiento.tipo))
              TextField(
                controller: numeroController,
                decoration: InputDecoration(
                  labelText: movimiento.tipo == 'transferencia'
                      ? 'Número de Boleta o Factura'
                      : (movimiento.tipo == 'don_jose'
                          ? 'Número de Boleta o Factura'
                          : (movimiento.tipo == 'otros_entrada' ||
                                  movimiento.tipo == 'otros_salida'
                              ? 'Motivo'
                              : 'Número')),
                  border: const OutlineInputBorder(),
                ),
                keyboardType: (movimiento.tipo == 'otros_entrada' ||
                        movimiento.tipo == 'otros_salida')
                    ? TextInputType.text
                    : TextInputType.number,
                inputFormatters: (movimiento.tipo == 'otros_entrada' ||
                        movimiento.tipo == 'otros_salida')
                    ? []
                    : [FilteringTextInputFormatter.digitsOnly],
              ),
            if (_tieneNumero(movimiento.tipo)) const SizedBox(height: 12),
            if (_tieneRut(movimiento.tipo))
              TextField(
                controller: rutController,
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
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (montoController.text.isNotEmpty) {
                final monto = _monto(montoController.text);
                if (monto <= 0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('El monto debe ser mayor a 0'),
                      backgroundColor: Colors.red,
                      duration: Duration(seconds: 2),
                    ),
                  );
                  return;
                }
                if (esDeposito && !_validarHora(horaController.text.trim())) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Hora inválida (use HH:mm)'),
                      backgroundColor: Colors.red,
                      duration: Duration(seconds: 2),
                    ),
                  );
                  return;
                }
                final rutTexto = rutController.text.trim();
                final sinRut = rutTexto.isEmpty || rutTexto == 'N/A';
                if (_tieneRut(movimiento.tipo) &&
                    !sinRut &&
                    !_validarRut(rutTexto)) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('RUT inválido'),
                      backgroundColor: Colors.red,
                      duration: Duration(seconds: 2),
                    ),
                  );

                  return;
                }

                // Verificar duplicados de número para nota de crédito

                if (movimiento.tipo == 'nota_credito' &&
                    numeroController.text.isNotEmpty &&
                    numeroController.text != movimiento.numero) {
                  final numeroExiste = _notasCredito.any((nc) =>
                      nc.numero == numeroController.text &&
                      nc.id != movimiento.id);

                  if (numeroExiste) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('El número de nota de crédito ya existe'),
                        backgroundColor: Colors.red,
                        duration: Duration(seconds: 2),
                      ),
                    );

                    return;
                  }
                }

                // Verificar duplicados de número para Don José

                String numeroGuardado = numeroController.text.trim();
                if (esDonJose) {
                  final tipoDoc =
                      movimiento.numero?.startsWith('Boleta') == true
                          ? 'Boleta'
                          : 'Factura';
                  numeroGuardado = numeroGuardado.isEmpty
                      ? tipoDoc
                      : '$tipoDoc $numeroGuardado';
                }

                if (movimiento.tipo == 'don_jose' &&
                    numeroGuardado.isNotEmpty &&
                    numeroGuardado != movimiento.numero) {
                  final numeroExiste = _donJose.any((d) =>
                      d.numero == numeroGuardado && d.id != movimiento.id);

                  if (numeroExiste) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('El número de Don José ya existe'),
                        backgroundColor: Colors.red,
                        duration: Duration(seconds: 2),
                      ),
                    );

                    return;
                  }
                }

                final movimientoActualizado = MovimientoSimple(
                  id: movimiento.id,
                  cierreId: movimiento.cierreId,
                  tipo: movimiento.tipo,
                  numero: _tieneNumero(movimiento.tipo) ? numeroGuardado : null,
                  rut: _tieneRut(movimiento.tipo)
                      ? (sinRut
                          ? (rutTexto == 'N/A' ? 'N/A' : null)
                          : rutTexto)
                      : null,
                  monto: monto,
                  fecha: movimiento.fecha,
                  horaDeposito: esDeposito
                      ? (horaController.text.isEmpty
                          ? null
                          : horaController.text)
                      : movimiento.horaDeposito,
                );

                await _db.updateMovimiento(movimientoActualizado);

                await _cargarDatos();

                if (context.mounted) Navigator.pop(context);
              }
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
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

    if (confirmado) {
      await _db.deleteFactura(id);

      await _cargarDatos();
    }
  }

  Future<void> _eliminarBoleta(int id) async {
    final confirmado =
        await _mostrarDialogoConfirmacion('¿Eliminar esta boleta de crédito?');

    if (confirmado) {
      await _db.deleteBoletaCredito(id);

      await _cargarDatos();
    }
  }

  Future<void> _eliminarPago(int id) async {
    final confirmado =
        await _mostrarDialogoConfirmacion('¿Eliminar este pago?');

    if (confirmado) {
      await _db.deletePago(id);

      await _cargarDatos();
    }
  }

  Future<void> _eliminarMovimiento(int id) async {
    final confirmado =
        await _mostrarDialogoConfirmacion('¿Eliminar este registro?');

    if (confirmado) {
      await _db.deleteMovimiento(id);

      await _cargarDatos();
    }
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
