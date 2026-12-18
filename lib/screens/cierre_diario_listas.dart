part of 'cierre_diario_screen.dart';

extension _CierreDiarioListas on _CierreDiarioScreenState {
  Widget _buildPanelListas() {
    final scrollController = _panelListasScrollController;

    final cards = <Widget>[];

    final facturasContado = _facturas.where((f) => f.esContado).toList();
    if (facturasContado.isNotEmpty) {
      cards.add(
          _buildLista('Facturas Contado', facturasContado, esContado: true));
    }

    final facturasCredito = _facturas.where((f) => f.esCredito).toList();
    if (facturasCredito.isNotEmpty) {
      cards.add(
          _buildLista('Facturas Crédito', facturasCredito, esContado: false));
    }

    if (_boletasCredito.isNotEmpty) {
      cards.add(_buildListaBoletas('Boletas Crédito', _boletasCredito));
    }
    if (_pagos.isNotEmpty) {
      cards.add(_buildListaPagos('Pagos', _pagos));
    }
    if (_transferencias.isNotEmpty) {
      cards.add(_buildListaMovimientos('Transferencias', _transferencias));
    }
    if (_cheques.isNotEmpty) {
      cards.add(_buildListaMovimientos('Cheques', _cheques));
    }
    if (_depositos.isNotEmpty) {
      cards.add(_buildListaMovimientos('Depósitos', _depositos));
    }
    if (_notasCredito.isNotEmpty) {
      cards.add(_buildListaMovimientos('Notas de Crédito', _notasCredito));
    }
    if (_otrosEntrada.isNotEmpty || _otrosSalida.isNotEmpty) {
      cards.add(_buildListaOtros('Otros', [..._otrosEntrada, ..._otrosSalida]));
    }
    if (_donJose.isNotEmpty) {
      final donJoseBoletas =
          _donJose.where((d) => d.numero?.startsWith('Boleta') ?? false).toList();
      final donJoseFacturas =
          _donJose.where((d) => d.numero?.startsWith('Factura') ?? false).toList();
      if (donJoseBoletas.isNotEmpty || donJoseFacturas.isNotEmpty) {
        cards.add(
            _buildListaDonJose('Don José', donJoseBoletas, donJoseFacturas));
      }
    }

    if (cards.isEmpty) {
      return const Center(
        child: Text(
          'No hay datos registrados',
          style: TextStyle(color: Colors.grey, fontSize: 16),
        ),
      );
    }

    return FocusTraversalGroup(
      child: LayoutBuilder(
        builder: (context, constraints) {
          return Column(
            children: [
              Expanded(
                child: Listener(
                  onPointerSignal: (event) {
                    if (event is PointerScrollEvent) {
                      final offset =
                          scrollController.offset + event.scrollDelta.dy;
                      scrollController.jumpTo(offset.clamp(
                        0.0,
                        scrollController.position.maxScrollExtent,
                      ));
                    }
                  },
                  child: Scrollbar(
                    controller: scrollController,
                    thumbVisibility: true,
                    child: ListView.separated(
                      controller: scrollController,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.all(16),
                      itemCount: cards.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(width: 16),
                      itemBuilder: (context, index) => cards[index],
                    ),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _sinRegistros() => const Padding(
        padding: EdgeInsets.all(8),
        child: Text('No hay registros',
            style: TextStyle(color: Colors.grey, fontSize: 14)),
      );

  Widget _fechaItem(DateTime fecha) =>
      Text(_dateFormat.format(fecha), style: const TextStyle(fontSize: 14));

  Widget _buildLista(String titulo, List<Factura> items,
      {bool esContado = true}) {
    final total = items.fold<double>(
        0,
        (sum, item) =>
            sum + (esContado ? item.montoContado : item.montoCredito));

    return PanelListaCierre(
      titulo: titulo,
      total: _formatCurrency(total),
      children: [
        if (items.isEmpty)
          _sinRegistros()
        else
          ...items.map((item) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('N° ${item.numero}',
                    style: const TextStyle(fontSize: 14)),
                subtitle: _fechaItem(item.fecha),
                trailing: AccionesItemCierre(
                  monto: _formatCurrency(
                      esContado ? item.montoContado : item.montoCredito),
                  onEditar: () => _editarFactura(item),
                  onEliminar: () => _eliminarFactura(item.id!),
                ),
              )),
      ],
    );
  }

  Widget _buildListaBoletas(String titulo, List<BoletaCredito> items) {
    final total = items.fold<double>(0, (sum, item) => sum + item.monto);
    return PanelListaCierre(
      titulo: titulo,
      total: _formatCurrency(total),
      children: [
        if (items.isEmpty)
          _sinRegistros()
        else
          ...items.map((item) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('RUT: ${item.rut}',
                    style: const TextStyle(fontSize: 14)),
                subtitle: _fechaItem(item.fecha),
                trailing: AccionesItemCierre(
                  monto: _formatCurrency(item.monto),
                  onEditar: () => _editarBoleta(item),
                  onEliminar: () => _eliminarBoleta(item.id!),
                ),
              )),
      ],
    );
  }

  Widget _buildListaPagos(String titulo, List<Pago> items) {
    final total = items.fold<double>(0, (sum, item) => sum + item.monto);
    return PanelListaCierre(
      titulo: titulo,
      total: _formatCurrency(total),
      children: [
        if (items.isEmpty)
          _sinRegistros()
        else
          ...items.map((item) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text('RUT: ${item.rut}',
                    style: const TextStyle(fontSize: 14)),
                subtitle: _fechaItem(item.fecha),
                trailing: AccionesItemCierre(
                  monto: _formatCurrency(item.monto),
                  onEditar: () => _editarPago(item),
                  onEliminar: () => _eliminarPago(item.id!),
                ),
              )),
      ],
    );
  }

  Widget _buildListaMovimientos(String titulo, List<MovimientoSimple> items) {
    final total = items.fold<double>(0, (sum, item) => sum + item.monto);
    return PanelListaCierre(
      titulo: titulo,
      total: _formatCurrency(total),
      children: [
        if (items.isEmpty)
          _sinRegistros()
        else
          ...items.map((item) => ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(
                  item.numero ??
                      (item.tipo == 'transferencia' ? item.rut : null) ??
                      (item.tipo == 'cheque'
                          ? (item.rut ?? 'Sin RUT')
                          : 'Sin info'),
                  style: const TextStyle(fontSize: 14),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _fechaItem(item.fecha),
                    if (item.tipo == 'deposito' &&
                        item.horaDeposito != null &&
                        item.horaDeposito!.isNotEmpty)
                      Text('Hora: ${item.horaDeposito}',
                          style: const TextStyle(
                              fontSize: 14, color: Colors.teal)),
                  ],
                ),
                trailing: AccionesItemCierre(
                  monto: _formatCurrency(item.monto),
                  onEditar: () => _editarMovimiento(item),
                  onEliminar: () => _eliminarMovimiento(item.id!),
                ),
              )),
      ],
    );
  }

  Widget _buildListaDonJose(String titulo, List<MovimientoSimple> boletas,
      List<MovimientoSimple> facturas) {
    final totalBoletas =
        boletas.fold<double>(0, (sum, item) => sum + item.monto);
    final totalFacturas =
        facturas.fold<double>(0, (sum, item) => sum + item.monto);

    Widget itemDonJose(MovimientoSimple item) {
      final conDetalle = item.numero != null && item.numero!.contains(' ');
      return ListTile(
        dense: true,
        contentPadding: EdgeInsets.zero,
        title: Text(
          conDetalle ? item.numero! : _dateFormat.format(item.fecha),
          style: const TextStyle(fontSize: 14),
        ),
        subtitle: conDetalle ? _fechaItem(item.fecha) : null,
        trailing: AccionesItemCierre(
          monto: _formatCurrency(item.monto),
          onEditar: () => _editarMovimiento(item),
          onEliminar: () => _eliminarMovimiento(item.id!),
        ),
      );
    }

    return PanelListaCierre(
      titulo: titulo,
      total: _formatCurrency(totalBoletas + totalFacturas),
      children: [
        if (boletas.isNotEmpty) ...[
          Semantics(
            header: true,
            child: const Text('Boletas',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.blue)),
          ),
          ...boletas.map(itemDonJose),
          Text('Subtotal Boletas: ${_formatCurrency(totalBoletas)}',
              style:
                  const TextStyle(fontSize: 14, fontStyle: FontStyle.italic)),
          const SizedBox(height: 8),
        ],
        if (facturas.isNotEmpty) ...[
          Semantics(
            header: true,
            child: const Text('Facturas',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.green)),
          ),
          ...facturas.map(itemDonJose),
          Text('Subtotal Facturas: ${_formatCurrency(totalFacturas)}',
              style:
                  const TextStyle(fontSize: 14, fontStyle: FontStyle.italic)),
          const SizedBox(height: 8),
        ],
      ],
    );
  }

  Widget _buildListaOtros(String titulo, List<MovimientoSimple> otros) {
    final otrosEntrada =
        otros.where((o) => o.tipo == 'otros_entrada').toList();
    final otrosSalida = otros.where((o) => o.tipo == 'otros_salida').toList();
    final totalEntrada =
        otrosEntrada.fold<double>(0, (sum, item) => sum + item.monto);
    final totalSalida =
        otrosSalida.fold<double>(0, (sum, item) => sum + item.monto);

    Widget itemOtros(MovimientoSimple item, Color color) => ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          title: Text(item.numero ?? 'Sin motivo',
              style: const TextStyle(fontSize: 14)),
          subtitle: _fechaItem(item.fecha),
          trailing: AccionesItemCierre(
            monto: _formatCurrency(item.monto),
            montoColor: color,
            onEditar: () => _editarMovimiento(item),
            onEliminar: () => _eliminarMovimiento(item.id!),
          ),
        );

    return PanelListaCierre(
      titulo: titulo,
      total: _formatCurrency(totalEntrada - totalSalida),
      children: [
        if (otrosEntrada.isNotEmpty) ...[
          Semantics(
            header: true,
            child: const Text('Entradas',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.green)),
          ),
          ...otrosEntrada.map((item) => itemOtros(item, Colors.green)),
          Text('Subtotal Entradas: ${_formatCurrency(totalEntrada)}',
              style:
                  const TextStyle(fontSize: 14, fontStyle: FontStyle.italic)),
          const SizedBox(height: 8),
        ],
        if (otrosSalida.isNotEmpty) ...[
          Semantics(
            header: true,
            child: const Text('Salidas',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: Colors.red)),
          ),
          ...otrosSalida.map((item) => itemOtros(item, Colors.red)),
          Text('Subtotal Salidas: ${_formatCurrency(totalSalida)}',
              style:
                  const TextStyle(fontSize: 14, fontStyle: FontStyle.italic)),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
