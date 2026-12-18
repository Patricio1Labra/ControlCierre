part of 'cierre_diario_screen.dart';

extension _CierreDiarioFormularios on _CierreDiarioScreenState {
  Widget _buildPanelFormularios() {
    return FocusTraversalGroup(
        child: SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text(
            'AGREGAR DATOS',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          if (_panelesVisibles['factura'] == true) ...[
            _buildFormularioFactura(),
            const Divider(height: 32),
          ],
          if (_panelesVisibles['boleta_credito'] == true) ...[
            _buildFormularioBoletaCredito(),
            const Divider(height: 32),
          ],
          if (_panelesVisibles['pago'] == true) ...[
            _buildFormularioPago(),
            const Divider(height: 32),
          ],
          if (_panelesVisibles['transferencia'] == true) ...[
            _buildFormularioTransferencia(),
            const Divider(height: 32),
          ],
          if (_panelesVisibles['cheque'] == true) ...[
            _buildFormularioCheque(),
            const Divider(height: 32),
          ],
          if (_panelesVisibles['deposito'] == true) ...[
            _buildFormularioDeposito(),
            const Divider(height: 32),
          ],
          if (_panelesVisibles['nota_credito'] == true) ...[
            _buildFormularioNotaCredito(),
            const Divider(height: 32),
          ],
          if (_panelesVisibles['otros'] == true) ...[
            _buildFormularioOtros(),
            const Divider(height: 32),
          ],
          if (_panelesVisibles['don_jose'] == true) _buildFormularioDonJose(),
        ],
      ),
    ));
  }

  Widget _buildFormularioFactura() {
    final numeroController = _facturaNumeroController;
    final focusInicio = _focusDeFormulario('factura');

    final montoContadoController = _facturaContadoController;
    final montoCreditoController = _facturaCreditoController;

    Future<void> agregar() => _runAlta(() async {
          final numero = numeroController.text.trim();
          final montoContado = _monto(montoContadoController.text);
          final montoCredito = _monto(montoCreditoController.text);
          if (numero.isEmpty) {
            _mostrarErrorAlta('Ingrese el número de factura');
            return;
          }
          if (montoContado <= 0 && montoCredito <= 0) {
            _mostrarErrorAlta('El monto debe ser mayor a 0');
            return;
          }
          if (_facturas.any((f) => f.numero == numero)) {
            _mostrarErrorAlta('El número de factura ya existe');
            return;
          }
          final factura = Factura(
            cierreId: _cierreActual!.id!,
            numero: numero,
            montoContado: montoContado,
            montoCredito: montoCredito,
            fecha: DateTime.now(),
          );
          await _db.insertFactura(factura);
          if (_modoFerreteria) {
            final numeroFactura = int.tryParse(numero);
            if (numeroFactura != null && numeroFactura > _ultimoNumeroFactura) {
              _actualizarEstado(() {
                _ultimoNumeroFactura = numeroFactura;
              });
              await PreferencesService.saveUltimoNumeroFactura(numeroFactura);
            }
          }
          await _cargarDatos();
          numeroController.clear();
          montoContadoController.clear();
          montoCreditoController.clear();
          _enfocarInicioFormulario('factura');
        });

    return StatefulBuilder(
      builder: (context, setStateLocal) {
        // Si está en modo ferretería, establecer el próximo número automáticamente como sugerencia

        if (_modoFerreteria && numeroController.text.isEmpty) {
          numeroController.text = (_ultimoNumeroFactura + 1).toString();
        }

        return Card(
          child: ExpansionTile(
            key: ValueKey('factura_$_panelExpandido'),
            initiallyExpanded: _panelExpandido == 0,
            onExpansionChanged: (expanded) {
              _handlePanelExpansion(0, expanded);
            },
            leading: const Icon(Icons.receipt, size: 20),
            title: const Text('Factura',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    CampoFormularioCierre(
                  controller: numeroController,
                  focusNode: focusInicio,
                  label: _modoFerreteria
                            ? 'Número (autoincrementa)'
                            : 'Número',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  helperText: _modoFerreteria
                            ? 'Editable para cambios de folio'
                            : null,
                  onSubmitted: (_) => agregar(),
                ),
                    const SizedBox(height: 8),
                    CampoFormularioCierre(
                  controller: montoContadoController,
                  textInputAction: TextInputAction.next,
                  label: 'Monto Contado',
                  keyboardType: TextInputType.number,
                  inputFormatters: [PesoInputFormatter()],
                  prefixText: '\$ ',
                  onSubmitted: (_) => agregar(),
                ),
                    const SizedBox(height: 8),
                    CampoFormularioCierre(
                  controller: montoCreditoController,
                  textInputAction: TextInputAction.done,
                  label: 'Monto Crédito',
                  keyboardType: TextInputType.number,
                  inputFormatters: [PesoInputFormatter()],
                  onSubmitted: (_) => agregar(),
                  prefixText: '\$ ',
                ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: agregar,
                        child: const Text('Agregar',
                            style: TextStyle(fontSize: 14)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildFormularioBoletaCredito() {
    final rutController = _boletaRutController;
    final focusInicio = _focusDeFormulario('boleta');

    final montoController = _boletaMontoController;

    Future<void> agregar() => _runAlta(() async {
          final monto = _monto(montoController.text);
          if (monto <= 0) {
            _mostrarErrorAlta('El monto debe ser mayor a 0');
            return;
          }
          final rutTexto = rutController.text.trim();
          if (rutTexto.isNotEmpty && !_validarRut(rutTexto)) {
            _mostrarErrorAlta('RUT inválido');
            return;
          }
          final boleta = BoletaCredito(
            cierreId: _cierreActual!.id!,
            rut: rutTexto.isEmpty ? 'N/A' : rutTexto,
            monto: monto,
            fecha: DateTime.now(),
          );
          await _db.insertBoletaCredito(boleta);
          await _cargarDatos();
          rutController.clear();
          montoController.clear();
          _enfocarInicioFormulario('boleta');
        });

    return Card(
      child: ExpansionTile(
        key: ValueKey('boleta_credito_$_panelExpandido'),
        initiallyExpanded: _panelExpandido == 1,
        onExpansionChanged: (expanded) {
          _handlePanelExpansion(1, expanded);
        },
        leading: const Icon(Icons.description, size: 20),
        title: const Text('Boleta Crédito',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                CampoFormularioCierre(
                  controller: rutController,
                  focusNode: focusInicio,
                  label: 'RUT Cliente (opcional)',
                  textInputAction: TextInputAction.next,
                  inputFormatters: [RutInputFormatter()],
                  onSubmitted: (_) => agregar(),
                ),
                const SizedBox(height: 8),
                CampoFormularioCierre(
                  controller: montoController,
                  label: 'Monto',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [PesoInputFormatter()],
                  onSubmitted: (_) => agregar(),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: agregar,
                    child:
                        const Text('Agregar', style: TextStyle(fontSize: 14)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormularioPago() {
    final rutController = _pagoRutController;
    final focusInicio = _focusDeFormulario('pago');

    final montoController = _pagoMontoController;

    Future<void> agregar() => _runAlta(() async {
          final monto = _monto(montoController.text);
          if (monto <= 0) {
            _mostrarErrorAlta('El monto debe ser mayor a 0');
            return;
          }
          final rutTexto = rutController.text.trim();
          if (rutTexto.isNotEmpty && !_validarRut(rutTexto)) {
            _mostrarErrorAlta('RUT inválido');
            return;
          }
          final pago = Pago(
            cierreId: _cierreActual!.id!,
            rut: rutTexto.isEmpty ? 'N/A' : rutTexto,
            monto: monto,
            fecha: DateTime.now(),
          );
          await _db.insertPago(pago);
          await _cargarDatos();
          rutController.clear();
          montoController.clear();
          _enfocarInicioFormulario('pago');
        });

    return Card(
      child: ExpansionTile(
        key: ValueKey('pago_$_panelExpandido'),
        initiallyExpanded: _panelExpandido == 2,
        onExpansionChanged: (expanded) {
          _handlePanelExpansion(2, expanded);
        },
        leading: const Icon(Icons.payments, size: 20),
        title: const Text('Pago',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                CampoFormularioCierre(
                  controller: rutController,
                  focusNode: focusInicio,
                  label: 'RUT Cliente (opcional)',
                  textInputAction: TextInputAction.next,
                  inputFormatters: [RutInputFormatter()],
                  onSubmitted: (_) => agregar(),
                ),
                const SizedBox(height: 8),
                CampoFormularioCierre(
                  controller: montoController,
                  label: 'Monto',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [PesoInputFormatter()],
                  onSubmitted: (_) => agregar(),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: agregar,
                    child:
                        const Text('Agregar', style: TextStyle(fontSize: 14)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormularioTransferencia() {
    final montoController = _transferenciaMontoController;
    final focusInicio = _focusDeFormulario('transferencia');

    final numeroBoletaFacturaController = _transferenciaNumeroController;

    Future<void> agregar() => _runAlta(() async {
          final monto = _monto(montoController.text);
          if (monto <= 0) {
            _mostrarErrorAlta('El monto debe ser mayor a 0');
            return;
          }
          final movimiento = MovimientoSimple(
            cierreId: _cierreActual!.id!,
            tipo: 'transferencia',
            numero: numeroBoletaFacturaController.text.isEmpty
                ? null
                : numeroBoletaFacturaController.text,
            monto: monto,
            fecha: DateTime.now(),
          );
          await _db.insertMovimiento(movimiento);
          await _cargarDatos();
          montoController.clear();
          numeroBoletaFacturaController.clear();
          _enfocarInicioFormulario('transferencia');
        });

    return Card(
      child: ExpansionTile(
        key: ValueKey('transferencia_$_panelExpandido'),
        initiallyExpanded: _panelExpandido == 3,
        onExpansionChanged: (expanded) {
          _handlePanelExpansion(3, expanded);
        },
        leading: const Icon(Icons.swap_horiz, size: 20),
        title: const Text('Transferencia',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                CampoFormularioCierre(
                  controller: numeroBoletaFacturaController,
                  focusNode: focusInicio,
                  label: 'Número de Boleta o Factura (opcional)',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onSubmitted: (_) => agregar(),
                ),
                const SizedBox(height: 8),
                CampoFormularioCierre(
                  controller: montoController,
                  textInputAction: TextInputAction.done,
                  label: 'Monto',
                  keyboardType: TextInputType.number,
                  inputFormatters: [PesoInputFormatter()],
                  onSubmitted: (_) => agregar(),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: agregar,
                    child:
                        const Text('Agregar', style: TextStyle(fontSize: 14)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormularioCheque() {
    final numeroController = _chequeNumeroController;
    final focusInicio = _focusDeFormulario('cheque');

    final rutController = _chequeRutController;

    final montoController = _chequeMontoController;

    Future<void> agregar() => _runAlta(() async {
          final monto = _monto(montoController.text);
          if (monto <= 0) {
            _mostrarErrorAlta('El monto debe ser mayor a 0');
            return;
          }
          final rutTexto = rutController.text.trim();
          if (rutTexto.isNotEmpty && !_validarRut(rutTexto)) {
            _mostrarErrorAlta('RUT inválido');
            return;
          }
          final movimiento = MovimientoSimple(
            cierreId: _cierreActual!.id!,
            tipo: 'cheque',
            numero: numeroController.text.isEmpty
                ? null
                : numeroController.text,
            rut: rutTexto.isEmpty ? null : rutTexto,
            monto: monto,
            fecha: DateTime.now(),
          );
          await _db.insertMovimiento(movimiento);
          await _cargarDatos();
          numeroController.clear();
          rutController.clear();
          montoController.clear();
          _enfocarInicioFormulario('cheque');
        });

    return Card(
      child: ExpansionTile(
        key: ValueKey('cheque_$_panelExpandido'),
        initiallyExpanded: _panelExpandido == 4,
        onExpansionChanged: (expanded) {
          _handlePanelExpansion(4, expanded);
        },
        leading: const Icon(Icons.request_quote, size: 20),
        title: const Text('Cheque',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                CampoFormularioCierre(
                  controller: numeroController,
                  focusNode: focusInicio,
                  label: 'Número (opcional)',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onSubmitted: (_) => agregar(),
                ),
                const SizedBox(height: 8),
                CampoFormularioCierre(
                  controller: rutController,
                  label: 'RUT (opcional)',
                  textInputAction: TextInputAction.next,
                  inputFormatters: [RutInputFormatter()],
                  onSubmitted: (_) => agregar(),
                ),
                const SizedBox(height: 8),
                CampoFormularioCierre(
                  controller: montoController,
                  label: 'Monto',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [PesoInputFormatter()],
                  onSubmitted: (_) => agregar(),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: agregar,
                    child:
                        const Text('Agregar', style: TextStyle(fontSize: 14)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormularioDeposito() {
    final montoController = _depositoMontoController;
    final focusInicio = _focusDeFormulario('deposito');
    final horaController = _depositoHoraController;

    Future<void> agregar() => _runAlta(() async {
          final monto = _monto(montoController.text);
          if (monto <= 0) {
            _mostrarErrorAlta('El monto debe ser mayor a 0');
            return;
          }
          if (!_validarHora(horaController.text.trim())) {
            _mostrarErrorAlta('Hora inválida (use HH:mm)');
            return;
          }
          final movimiento = MovimientoSimple(
            cierreId: _cierreActual!.id!,
            tipo: 'deposito',
            monto: monto,
            fecha: DateTime.now(),
            horaDeposito: horaController.text.isEmpty ? null : horaController.text,
          );
          await _db.insertMovimiento(movimiento);
          await _cargarDatos();
          montoController.clear();
          horaController.clear();
          _enfocarInicioFormulario('deposito');
        });

    return Card(
      child: ExpansionTile(
        key: ValueKey('deposito_$_panelExpandido'),
        initiallyExpanded: _panelExpandido == 5,
        onExpansionChanged: (expanded) {
          _handlePanelExpansion(5, expanded);
        },
        leading: const Icon(Icons.account_balance, size: 20),
        title: const Text('Depósito',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                CampoFormularioCierre(
                  controller: montoController,
                  focusNode: focusInicio,
                  textInputAction: TextInputAction.next,
                  label: 'Monto',
                  keyboardType: TextInputType.number,
                  inputFormatters: [PesoInputFormatter()],
                  onSubmitted: (_) => agregar(),
                ),
                const SizedBox(height: 8),
                CampoFormularioCierre(
                  controller: horaController,
                  textInputAction: TextInputAction.done,
                  label: 'Hora (opcional, HH:mm)',
                  keyboardType: TextInputType.datetime,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(4),
                    HoraInputFormatter(),
                  ],
                  onSubmitted: (_) => agregar(),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: agregar,
                    child:
                        const Text('Agregar', style: TextStyle(fontSize: 14)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormularioNotaCredito() {
    final numeroController = _notaNumeroController;
    final focusInicio = _focusDeFormulario('nota');

    final montoController = _notaMontoController;

    Future<void> agregar() => _runAlta(() async {
          final monto = _monto(montoController.text);
          if (monto <= 0) {
            _mostrarErrorAlta('El monto debe ser mayor a 0');
            return;
          }
          final numero = numeroController.text;
          if (numero.isNotEmpty &&
              _notasCredito.any((nc) => nc.numero == numero)) {
            _mostrarErrorAlta('El número de nota de crédito ya existe');
            return;
          }
          final movimiento = MovimientoSimple(
            cierreId: _cierreActual!.id!,
            tipo: 'nota_credito',
            numero: numero,
            monto: monto,
            fecha: DateTime.now(),
          );
          await _db.insertMovimiento(movimiento);
          await _cargarDatos();
          numeroController.clear();
          montoController.clear();
          _enfocarInicioFormulario('nota');
        });

    return Card(
      child: ExpansionTile(
        key: ValueKey('nota_credito_$_panelExpandido'),
        initiallyExpanded: _panelExpandido == 6,
        onExpansionChanged: (expanded) {
          _handlePanelExpansion(6, expanded);
        },
        leading: const Icon(Icons.note, size: 20),
        title: const Text('Nota Crédito',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                CampoFormularioCierre(
                  controller: numeroController,
                  focusNode: focusInicio,
                  label: 'Número',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onSubmitted: (_) => agregar(),
                ),
                const SizedBox(height: 8),
                CampoFormularioCierre(
                  controller: montoController,
                  label: 'Monto',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [PesoInputFormatter()],
                  onSubmitted: (_) => agregar(),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: agregar,
                    child:
                        const Text('Agregar', style: TextStyle(fontSize: 14)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormularioOtros() {
    final motivoController = _otrosMotivoController;
    final focusInicio = _focusDeFormulario('otros');

    final montoController = _otrosMontoController;

    Future<void> agregar() => _runAlta(() async {
          final monto = _monto(montoController.text);
          if (motivoController.text.trim().isEmpty) {
            _mostrarErrorAlta('Ingrese el motivo');
            return;
          }
          if (monto <= 0) {
            _mostrarErrorAlta('El monto debe ser mayor a 0');
            return;
          }
          final tipo = _otrosEsIngreso ? 'otros_entrada' : 'otros_salida';
          final movimiento = MovimientoSimple(
            cierreId: _cierreActual!.id!,
            tipo: tipo,
            numero: motivoController.text.trim(),
            monto: monto,
            fecha: DateTime.now(),
          );
          await _db.insertMovimiento(movimiento);
          await _cargarDatos();
          motivoController.clear();
          montoController.clear();
          _enfocarInicioFormulario('otros');
        });

    return Card(
      child: ExpansionTile(
        key: ValueKey('otros_$_panelExpandido'),
        initiallyExpanded: _panelExpandido == 7,
        onExpansionChanged: (expanded) {
          _handlePanelExpansion(7, expanded);
        },
        leading: const Icon(Icons.more_horiz, size: 20),
        title: const Text('Otros',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_otrosEsIngreso ? 'Ingreso' : 'Salida',
                style: const TextStyle(fontSize: 14)),
            Transform.scale(
              scale: 0.8,
              child: Switch(
                value: _otrosEsIngreso,
                onChanged: (value) {
                  _actualizarEstado(() {
                    _otrosEsIngreso = value;
                  });
                },
              ),
            ),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                CampoFormularioCierre(
                  controller: motivoController,
                  focusNode: focusInicio,
                  label: 'Motivo',
                  textInputAction: TextInputAction.next,
                  onSubmitted: (_) => agregar(),
                ),
                const SizedBox(height: 8),
                CampoFormularioCierre(
                  controller: montoController,
                  label: 'Monto',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [PesoInputFormatter()],
                  onSubmitted: (_) => agregar(),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: agregar,
                    child:
                        const Text('Agregar', style: TextStyle(fontSize: 14)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFormularioDonJose() {
    final numeroController = _donJoseNumeroController;
    final focusInicio = _focusDeFormulario('don_jose');

    final montoController = _donJoseMontoController;

    Future<void> agregar() => _runAlta(() async {
          final monto = _monto(montoController.text);
          if (monto <= 0) {
            _mostrarErrorAlta('El monto debe ser mayor a 0');
            return;
          }
          final tipoDoc = _donJoseEsBoleta ? 'Boleta' : 'Factura';
          final numero = numeroController.text.trim();
          final numeroFinal = numero.isEmpty ? tipoDoc : '$tipoDoc $numero';
          if (numero.isNotEmpty &&
              _donJose.any((d) => d.numero == numeroFinal)) {
            _mostrarErrorAlta('El número de $tipoDoc de Don José ya existe');
            return;
          }
          final movimiento = MovimientoSimple(
            cierreId: _cierreActual!.id!,
            tipo: 'don_jose',
            numero: numeroFinal,
            monto: monto,
            fecha: DateTime.now(),
          );
          await _db.insertMovimiento(movimiento);
          await _cargarDatos();
          numeroController.clear();
          montoController.clear();
          _enfocarInicioFormulario('don_jose');
        });

    return StatefulBuilder(
      builder: (context, setStateLocal) {
        return Card(
          child: ExpansionTile(
            key: ValueKey('don_jose_$_panelExpandido'),
            initiallyExpanded: _panelExpandido == 8,
            onExpansionChanged: (expanded) {
              _handlePanelExpansion(8, expanded);
            },
            leading: const Icon(Icons.person, size: 20),
            title: const Text('Don José',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_donJoseEsBoleta ? 'Boleta' : 'Factura',
                    style: const TextStyle(fontSize: 14)),
                Transform.scale(
                  scale: 0.8,
                  child: Switch(
                    value: _donJoseEsBoleta,
                    onChanged: (value) {
                      _actualizarEstado(() {
                        _donJoseEsBoleta = value;
                      });
                    },
                  ),
                ),
              ],
            ),
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    CampoFormularioCierre(
                  controller: numeroController,
                  focusNode: focusInicio,
                  label: 'Número (opcional)',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onSubmitted: (_) => agregar(),
                ),
                    const SizedBox(height: 8),
                    CampoFormularioCierre(
                  controller: montoController,
                  label: 'Monto',
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [PesoInputFormatter()],
                  onSubmitted: (_) => agregar(),
                ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: agregar,
                        child: const Text('Agregar',
                            style: TextStyle(fontSize: 14)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

}
