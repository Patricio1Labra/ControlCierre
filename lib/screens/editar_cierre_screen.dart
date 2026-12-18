import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import 'package:sqflite/sqflite.dart';
import '../models/cierre_caja.dart';
import '../models/factura.dart';
import '../models/boleta_credito.dart';
import '../models/pago.dart';
import '../models/movimiento_simple.dart';
import '../models/correccion_cierre.dart';
import '../services/database_service.dart';
import '../services/pdf_service.dart';
import '../services/thermal_print_service.dart';
import '../services/preferences_service.dart';
import '../utils/peso_input_formatter.dart';
import '../utils/input_formatters.dart';
import '../utils/validaciones.dart' as validaciones;

part 'editar_cierre_edicion.dart';
part 'editar_cierre_agregar.dart';
part 'editar_cierre_guardar_imprimir.dart';

class EditarCierreScreen extends StatefulWidget {
  final CierreCaja cierre;

  const EditarCierreScreen({super.key, required this.cierre});

  @override
  State<EditarCierreScreen> createState() => _EditarCierreScreenState();
}

class _EditarCierreScreenState extends State<EditarCierreScreen> {
  final _db = DatabaseService.instance;
  final _dateFormat = DateFormat('dd/MM/yyyy');
  final _numberFormat = NumberFormat('#,##0', 'es_CL');

  // Cierre vigente (se actualiza al guardar para no reimprimir valores viejos)
  late CierreCaja _cierreActual;

  // Controllers para montos principales
  late TextEditingController _efectivoController;
  late TextEditingController _tarjetasController;

  // Listas de documentos
  List<Factura> _facturas = [];
  List<BoletaCredito> _boletasCredito = [];
  List<Pago> _pagos = [];
  List<MovimientoSimple> _transferencias = [];
  List<MovimientoSimple> _cheques = [];
  List<MovimientoSimple> _depositos = [];
  List<MovimientoSimple> _notasCredito = [];
  List<MovimientoSimple> _otrosEntrada = [];
  List<MovimientoSimple> _otrosSalida = [];
  List<MovimientoSimple> _donJose = [];

  // Lista de correcciones a guardar

  bool _isLoading = true;
  bool _hasChanges = false;

  bool _validarHora(String hora) => validaciones.validarHora(hora);

  bool _validarRut(String rut) => validaciones.validarRut(rut);

  void _mostrarErrorDialogo(BuildContext dialogContext, String mensaje) {
    ScaffoldMessenger.of(dialogContext).showSnackBar(
      SnackBar(content: Text(mensaje), backgroundColor: Colors.red),
    );
  }

  String _formatCurrency(double amount) {
    return '\$${_numberFormat.format(amount)}';
  }

  double _monto(String texto) {
    return double.tryParse(
            texto.replaceAll('.', '').replaceAll(',', '').trim()) ??
        0;
  }

  @override
  void initState() {
    super.initState();
    _cierreActual = widget.cierre;
    _efectivoController = TextEditingController(
      text: _numberFormat.format(_cierreActual.efectivo),
    );
    _tarjetasController = TextEditingController(
      text: _numberFormat.format(_cierreActual.tarjetas),
    );
    _cargarDatos();
  }

  @override
  void dispose() {
    _efectivoController.dispose();
    _tarjetasController.dispose();
    super.dispose();
  }

  Future<void> _cargarDatos() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      final facturas = await _db.getFacturasByCierre(_cierreActual.id!);
      final boletas = await _db.getBoletasCreditoByCierre(_cierreActual.id!);
      final pagos = await _db.getPagosByCierre(_cierreActual.id!);
      final transferencias = await _db.getMovimientosByCierre(_cierreActual.id!,
          tipo: 'transferencia');
      final cheques =
          await _db.getMovimientosByCierre(_cierreActual.id!, tipo: 'cheque');
      final depositos =
          await _db.getMovimientosByCierre(_cierreActual.id!, tipo: 'deposito');
      final notasCredito = await _db.getMovimientosByCierre(_cierreActual.id!,
          tipo: 'nota_credito');
      final otrosEntrada = await _db.getMovimientosByCierre(_cierreActual.id!,
          tipo: 'otros_entrada');
      final otrosSalida = await _db.getMovimientosByCierre(_cierreActual.id!,
          tipo: 'otros_salida');
      final donJose = await _db.getDonJoseByCierre(_cierreActual.id!);

      if (!mounted) return;
      setState(() {
        _facturas = facturas;
        _boletasCredito = boletas;
        _pagos = pagos;
        _transferencias = transferencias;
        _cheques = cheques;
        _depositos = depositos;
        _notasCredito = notasCredito;
        _otrosEntrada = otrosEntrada;
        _otrosSalida = otrosSalida;
        _donJose = donJose;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al cargar datos: $e')),
      );
    }
  }

  CorreccionCierre _crearCorreccion(String descripcion, String tipoDoc,
      String? numeroDoc, String campo, String? valorAntes, String? valorNuevo) {
    return CorreccionCierre(
      cierreId: _cierreActual.id!,
      fechaCorreccion: DateTime.now(),
      tipoDocumento: tipoDoc,
      numeroDocumento: numeroDoc,
      campoModificado: campo,
      valorAnterior: valorAntes,
      valorNuevo: valorNuevo,
      descripcion: descripcion,
    );
  }

  Future<void> _aplicarAtomico({
    required Future<dynamic> Function(DatabaseExecutor db) operacion,
    required String descripcion,
    required String tipoDoc,
    String? numeroDoc,
    required String campo,
    String? valorAntes,
    String? valorNuevo,
  }) async {
    final correccion = _crearCorreccion(
      descripcion,
      tipoDoc,
      numeroDoc,
      campo,
      valorAntes,
      valorNuevo,
    );
    await _db.ejecutarAtomico(operacion, correccion: correccion);
  }

  // FACTURAS

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title:
            Text('Editar Cierre - ${_dateFormat.format(_cierreActual.fecha)}'),
        actions: [
          if (_hasChanges)
            IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), 
              icon: const Icon(Icons.save),
              tooltip: 'Guardar cambios',
              onPressed: _guardarCambios,
            ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.print),
            tooltip: 'Opciones de impresión',
            onSelected: (value) {
              switch (value) {
                case 'dialogo':
                  _imprimirDialogo();
                  break;
                case 'directo':
                  _imprimirDirecto();
                  break;
                case 'pdf':
                  _guardarPDF();
                  break;
              }
            },
            itemBuilder: (context) => [
              const PopupMenuItem(
                value: 'dialogo',
                child: Row(
                  children: [
                    Icon(Icons.print, size: 20),
                    SizedBox(width: 8),
                    Text('Imprimir con diálogo'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'directo',
                child: Row(
                  children: [
                    Icon(Icons.print_outlined, size: 20),
                    SizedBox(width: 8),
                    Text('Imprimir directo'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'pdf',
                child: Row(
                  children: [
                    Icon(Icons.picture_as_pdf, size: 20),
                    SizedBox(width: 8),
                    Text('Guardar PDF'),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Información del cierre y Montos Principales
                  IntrinsicHeight(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Sesión
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text('Sesión ${_cierreActual.numeroSesion}',
                                    style:
                                        Theme.of(context).textTheme.titleLarge),
                                const SizedBox(height: 8),
                                Text(
                                    'Fecha: ${_dateFormat.format(_cierreActual.fecha)}'),
                                if (_cierreActual.nombreCajero != null)
                                  Text('Cajero: ${_cierreActual.nombreCajero}'),
                                Text(
                                    'Estado: ${_cierreActual.cerrada ? "Cerrada" : "Abierta"}'),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        // Montos Principales
                        Expanded(
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Semantics(
                                    header: true,
                                    child: Text('Montos Principales',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleMedium),
                                  ),
                                  const SizedBox(height: 16),
                                  TextField(
                                    controller: _efectivoController,
                                    onChanged: (_) {
                                      if (!_hasChanges) {
                                        setState(() => _hasChanges = true);
                                      }
                                    },
                                    decoration: const InputDecoration(
                                        labelText: 'Efectivo',
                                        prefixText: '\$',
                                        border: OutlineInputBorder()),
                                    keyboardType: TextInputType.number,
                                    textInputAction: TextInputAction.next,
                                    inputFormatters: [PesoInputFormatter()],
                                  ),
                                  const SizedBox(height: 16),
                                  TextField(
                                    controller: _tarjetasController,
                                    onChanged: (_) {
                                      if (!_hasChanges) {
                                        setState(() => _hasChanges = true);
                                      }
                                    },
                                    decoration: const InputDecoration(
                                        labelText: 'Tarjetas',
                                        prefixText: '\$',
                                        border: OutlineInputBorder()),
                                    keyboardType: TextInputType.number,
                                    textInputAction: TextInputAction.done,
                                    inputFormatters: [PesoInputFormatter()],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  // Documentos
                  _buildDocumentoCard(
                    'Facturas',
                    Icons.receipt,
                    Colors.blue,
                    _facturas
                        .map((f) => Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: Icon(
                                    f.esMixto
                                        ? Icons.receipt_long
                                        : (f.esCredito
                                            ? Icons.credit_card
                                            : Icons.attach_money),
                                    color: f.esMixto
                                        ? Colors.purple
                                        : (f.esCredito
                                            ? Colors.orange
                                            : Colors.green)),
                                title: Text('Factura #${f.numero}'),
                                subtitle: Text(f.esMixto
                                    ? 'Crédito: ${_formatCurrency(f.montoCredito)} | Contado: ${_formatCurrency(f.montoContado)}'
                                    : (f.esCredito
                                        ? 'Crédito - ${_formatCurrency(f.monto)}'
                                        : 'Contado - ${_formatCurrency(f.monto)}')),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: 'Editar', 
                                        icon: const Icon(Icons.edit),
                                        onPressed: () => _editarFactura(f)),
                                    IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: 'Eliminar', 
                                        icon: const Icon(Icons.delete),
                                        onPressed: () => _eliminarFactura(f)),
                                  ],
                                ),
                              ),
                            ))
                        .toList(),
                    _agregarFactura,
                  ),

                  _buildDocumentoCard(
                    'Boletas a Crédito',
                    Icons.credit_score,
                    Colors.orange,
                    _boletasCredito
                        .map((b) => Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: const Icon(Icons.credit_score,
                                    color: Colors.orange),
                                title: Text('RUT: ${b.rut}'),
                                subtitle: Text(_formatCurrency(b.monto)),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: 'Editar', 
                                        icon: const Icon(Icons.edit),
                                        onPressed: () =>
                                            _editarBoletaCredito(b)),
                                    IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: 'Eliminar', 
                                        icon: const Icon(Icons.delete),
                                        onPressed: () =>
                                            _eliminarBoletaCredito(b)),
                                  ],
                                ),
                              ),
                            ))
                        .toList(),
                    _agregarBoletaCredito,
                  ),

                  _buildDocumentoCard(
                    'Pagos',
                    Icons.payment,
                    Colors.green,
                    _pagos
                        .map((p) => Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: const Icon(Icons.payment,
                                    color: Colors.green),
                                title: Text('RUT: ${p.rut}'),
                                subtitle: Text(_formatCurrency(p.monto)),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: 'Editar', 
                                        icon: const Icon(Icons.edit),
                                        onPressed: () => _editarPago(p)),
                                    IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: 'Eliminar', 
                                        icon: const Icon(Icons.delete),
                                        onPressed: () => _eliminarPago(p)),
                                  ],
                                ),
                              ),
                            ))
                        .toList(),
                    _agregarPago,
                  ),

                  _buildDocumentoCard(
                    'Transferencias',
                    Icons.swap_horiz,
                    Colors.purple,
                    _transferencias
                        .map((t) => Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: const Icon(Icons.swap_horiz,
                                    color: Colors.purple),
                                title: Text(_formatCurrency(t.monto)),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: 'Editar', 
                                        icon: const Icon(Icons.edit),
                                        onPressed: () => _editarMovimiento(
                                            t, 'Transferencia')),
                                    IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: 'Eliminar', 
                                        icon: const Icon(Icons.delete),
                                        onPressed: () => _eliminarMovimiento(
                                            t, 'Transferencia')),
                                  ],
                                ),
                              ),
                            ))
                        .toList(),
                    () => _agregarMovimiento('transferencia', 'Transferencia'),
                  ),

                  _buildDocumentoCard(
                    'Cheques',
                    Icons.card_giftcard,
                    Colors.brown,
                    _cheques
                        .map((c) => Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: const Icon(Icons.card_giftcard,
                                    color: Colors.brown),
                                title: Text(
                                    '${c.numero != null ? "Cheque #${c.numero}" : "Cheque"}${c.rut != null ? " - RUT: ${c.rut}" : ""}'),
                                subtitle: Text(_formatCurrency(c.monto)),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: 'Editar', 
                                        icon: const Icon(Icons.edit),
                                        onPressed: () =>
                                            _editarMovimiento(c, 'Cheque')),
                                    IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: 'Eliminar', 
                                        icon: const Icon(Icons.delete),
                                        onPressed: () =>
                                            _eliminarMovimiento(c, 'Cheque')),
                                  ],
                                ),
                              ),
                            ))
                        .toList(),
                    () => _agregarMovimiento('cheque', 'Cheque'),
                  ),

                  _buildDocumentoCard(
                    'Depósitos',
                    Icons.account_balance,
                    Colors.teal,
                    _depositos
                        .map((d) => Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: const Icon(Icons.account_balance,
                                    color: Colors.teal),
                                title: Text(_formatCurrency(d.monto)),
                                subtitle: d.horaDeposito != null &&
                                        d.horaDeposito!.isNotEmpty
                                    ? Text('Hora: ${d.horaDeposito}')
                                    : null,
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: 'Editar', 
                                        icon: const Icon(Icons.edit),
                                        onPressed: () =>
                                            _editarMovimiento(d, 'Depósito')),
                                    IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: 'Eliminar', 
                                        icon: const Icon(Icons.delete),
                                        onPressed: () =>
                                            _eliminarMovimiento(d, 'Depósito')),
                                  ],
                                ),
                              ),
                            ))
                        .toList(),
                    () => _agregarMovimiento('deposito', 'Depósito'),
                  ),

                  _buildDocumentoCard(
                    'Notas de Crédito',
                    Icons.note,
                    Colors.red,
                    _notasCredito
                        .map((n) => Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading:
                                    const Icon(Icons.note, color: Colors.red),
                                title: Text(n.numero != null
                                    ? 'Nota #${n.numero}'
                                    : 'Nota de Crédito'),
                                subtitle: Text(_formatCurrency(n.monto)),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: 'Editar', 
                                        icon: const Icon(Icons.edit),
                                        onPressed: () => _editarMovimiento(
                                            n, 'Nota Crédito')),
                                    IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: 'Eliminar', 
                                        icon: const Icon(Icons.delete),
                                        onPressed: () => _eliminarMovimiento(
                                            n, 'Nota Crédito')),
                                  ],
                                ),
                              ),
                            ))
                        .toList(),
                    () => _agregarMovimiento('nota_credito', 'Nota Crédito'),
                  ),

                  _buildDocumentoCard(
                    'Otros (Entrada)',
                    Icons.add_circle,
                    Colors.indigo,
                    _otrosEntrada
                        .map((o) => Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: const Icon(Icons.add_circle,
                                    color: Colors.indigo),
                                title: Text(_formatCurrency(o.monto)),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: 'Editar', 
                                        icon: const Icon(Icons.edit),
                                        onPressed: () => _editarMovimiento(
                                            o, 'Otros Entrada')),
                                    IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: 'Eliminar', 
                                        icon: const Icon(Icons.delete),
                                        onPressed: () => _eliminarMovimiento(
                                            o, 'Otros Entrada')),
                                  ],
                                ),
                              ),
                            ))
                        .toList(),
                    () => _agregarMovimiento('otros_entrada', 'Otros Entrada'),
                  ),

                  _buildDocumentoCard(
                    'Otros (Salida)',
                    Icons.remove_circle,
                    Colors.deepOrange,
                    _otrosSalida
                        .map((o) => Card(
                              margin: const EdgeInsets.only(bottom: 8),
                              child: ListTile(
                                leading: const Icon(Icons.remove_circle,
                                    color: Colors.deepOrange),
                                title: Text(_formatCurrency(o.monto)),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: 'Editar', 
                                        icon: const Icon(Icons.edit),
                                        onPressed: () => _editarMovimiento(
                                            o, 'Otros Salida')),
                                    IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: 'Eliminar', 
                                        icon: const Icon(Icons.delete),
                                        onPressed: () => _eliminarMovimiento(
                                            o, 'Otros Salida')),
                                  ],
                                ),
                              ),
                            ))
                        .toList(),
                    () => _agregarMovimiento('otros_salida', 'Otros Salida'),
                  ),

                  if (_donJose.isNotEmpty) ...[
                    _buildDocumentoCard(
                      'Don José',
                      Icons.store,
                      Colors.amber,
                      _donJose
                          .map((d) => Card(
                                margin: const EdgeInsets.only(bottom: 8),
                                child: ListTile(
                                  leading: const Icon(Icons.store,
                                      color: Colors.amber),
                                  title: Text(d.numero ?? 'Sin número'),
                                  subtitle: Text(_formatCurrency(d.monto)),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: 'Editar', 
                                          icon: const Icon(Icons.edit),
                                          onPressed: () =>
                                              _editarMovimiento(d, 'Don José')),
                                      IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), tooltip: 'Eliminar', 
                                          icon: const Icon(Icons.delete),
                                          onPressed: () => _eliminarMovimiento(
                                              d, 'Don José')),
                                    ],
                                  ),
                                ),
                              ))
                          .toList(),
                      null,
                    ),
                  ],

                  // Botón guardar
                  if (_hasChanges)
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        icon: const Icon(Icons.save),
                        label: const Text('Guardar Cambios'),
                        onPressed: _guardarCambios,
                        style: ElevatedButton.styleFrom(
                            padding: const EdgeInsets.all(16)),
                      ),
                    ),
                ],
              ),
            ),
    );
  }

  void _actualizarEstado(VoidCallback fn) => setState(fn);
}
