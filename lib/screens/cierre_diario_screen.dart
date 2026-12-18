import 'dart:io';
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import 'package:flutter/gestures.dart';

import 'package:flutter/services.dart';
import '../utils/peso_input_formatter.dart';
import '../utils/input_formatters.dart';
import '../utils/validaciones.dart' as validaciones;

import 'package:intl/intl.dart';

import 'package:file_picker/file_picker.dart';

import 'package:printing/printing.dart';
import 'package:sqflite/sqflite.dart';

import '../models/cierre_caja.dart';

import '../models/factura.dart';

import '../models/boleta_credito.dart';

import '../models/pago.dart';

import '../models/movimiento_simple.dart';

import '../models/correccion_cierre.dart';

import '../models/tarjeta.dart';

import '../models/configuracion_impresion.dart';

import '../services/database_service.dart';

import '../services/pdf_service.dart';

import '../services/preferences_service.dart';

import '../services/thermal_print_service.dart';

import '../services/update_service.dart';

import '../services/logger_service.dart';

import '../services/google_drive_service.dart';

import '../widgets/update_dialog.dart';
import '../widgets/cierre_widgets.dart';

import 'historial_cierres_screen.dart';

import 'configuracion_google_drive_screen.dart';

part 'cierre_diario_formularios.dart';
part 'cierre_diario_listas.dart';
part 'cierre_diario_edicion.dart';
part 'cierre_diario_configuracion.dart';
part 'cierre_diario_cierre_dia.dart';

class CierreDiarioScreen extends StatefulWidget {
  const CierreDiarioScreen({super.key});

  @override
  State<CierreDiarioScreen> createState() => _CierreDiarioScreenState();
}

class _ClockTitle extends StatefulWidget {
  final String nombreCaja;
  const _ClockTitle({required this.nombreCaja});

  @override
  State<_ClockTitle> createState() => _ClockTitleState();
}

class _ClockTitleState extends State<_ClockTitle> {
  Timer? _timer;
  final _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

  @override
  void initState() {
    super.initState();
    // Actualizar cada segundo para que el minuto mostrado coincida con el reloj del sistema
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final now = _dateFormat.format(DateTime.now());
    return Text(widget.nombreCaja.isEmpty
        ? 'Control de Cierre - $now'
        : 'Control de Cierre - ${widget.nombreCaja} - $now');
  }
}

class _CierreDiarioScreenState extends State<CierreDiarioScreen> {
  final _db = DatabaseService.instance;

  final _dateFormat = DateFormat('dd/MM/yyyy HH:mm');

  final _numberFormat = NumberFormat('#,##0', 'es_CL');

  String _formatCurrency(double amount) {
    return '\$${_numberFormat.format(amount)}';
  }

  double _monto(String texto) {
    return double.tryParse(
            texto.replaceAll('.', '').replaceAll(',', '').trim()) ??
        0;
  }

  bool _procesandoAlta = false;

  Future<void> _runAlta(Future<void> Function() accion) async {
    if (_procesandoAlta) return;
    _procesandoAlta = true;
    try {
      await accion();
    } finally {
      _procesandoAlta = false;
    }
  }

  void _mostrarErrorAlta(String mensaje) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(mensaje),
      backgroundColor: Colors.red,
      duration: const Duration(seconds: 2),
    ));
  }

  void _mostrarErrorDialogo(BuildContext dialogContext, String mensaje) {
    ScaffoldMessenger.of(dialogContext).showSnackBar(
      SnackBar(
        content: Text(mensaje),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  CorreccionCierre _crearCorreccion(String descripcion, String tipoDoc,
      String? numeroDoc, String campo, String? valorAntes, String? valorNuevo) {
    return CorreccionCierre(
      cierreId: _cierreActual!.id!,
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

  bool _validarRut(String rut) => validaciones.validarRut(rut);

  bool _validarHora(String hora) => validaciones.validarHora(hora);

  CierreCaja? _cierreActual;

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

  List<Tarjeta> _tarjetas = [];

  final _facturaNumeroController = TextEditingController();
  final _facturaContadoController = TextEditingController();
  final _facturaCreditoController = TextEditingController();
  final _boletaRutController = TextEditingController();
  final _boletaMontoController = TextEditingController();
  final _pagoRutController = TextEditingController();
  final _pagoMontoController = TextEditingController();
  final _transferenciaMontoController = TextEditingController();
  final _transferenciaNumeroController = TextEditingController();
  final _chequeNumeroController = TextEditingController();
  final _chequeRutController = TextEditingController();
  final _chequeMontoController = TextEditingController();
  final _depositoMontoController = TextEditingController();
  final _depositoHoraController = TextEditingController();
  final _notaNumeroController = TextEditingController();
  final _notaMontoController = TextEditingController();
  final _otrosMotivoController = TextEditingController();
  final _otrosMontoController = TextEditingController();
  final _donJoseNumeroController = TextEditingController();
  final _donJoseMontoController = TextEditingController();
  final _panelListasScrollController = ScrollController();
  final Map<String, FocusNode> _focusInicioFormulario = {};

  FocusNode _focusDeFormulario(String clave) =>
      _focusInicioFormulario.putIfAbsent(clave, FocusNode.new);

  void _enfocarInicioFormulario(String clave) {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final nodo = _focusInicioFormulario[clave];
      if (nodo != null && nodo.canRequestFocus) nodo.requestFocus();
    });
  }

  // Configuraciones

  bool _modoFerreteria = false;

  int _ultimoNumeroFactura = 0;

  String _rutaGuardadoLocal = '';

  String _rutaGuardadoServidor = '';

  String _nombreCaja = '';

  String _printerName = '';

  // Visibilidad de paneles (solo en modo no-ferretería)

  final Map<String, bool> _panelesVisibles = {
    'factura': true,
    'boleta_credito': true,
    'pago': true,
    'transferencia': true,
    'cheque': true,
    'deposito': true,
    'nota_credito': true,
    'otros': true,
    'don_jose': true,
  };

  // Estados de toggles para mantener después de agregar

  bool _donJoseEsBoleta = true;

  bool _otrosEsIngreso = true;

  // Control de expansión de paneles (solo uno abierto a la vez)

  int? _panelExpandido; // null = todos cerrados, 0-8 = panel específico abierto

  void _handlePanelExpansion(int panelIndex, bool isExpanded) {
    setState(() {
      _panelExpandido = isExpanded ? panelIndex : null;
    });
  }

  // Ancho del panel izquierdo en píxeles

  double _leftPanelWidth = 0.3; // 400px por defecto

  @override
  void initState() {
    super.initState();

    _inicializar();
  }

  Future<void> _inicializar() async {
    await _cargarPreferencias();
    if (!mounted) return;
    await _cargarCierreActual();
  }

  void _sugerirProximoNumeroFacturaSiCorresponde() {
    if (_modoFerreteria && _facturaNumeroController.text.isEmpty) {
      _facturaNumeroController.text = (_ultimoNumeroFactura + 1).toString();
    }
  }

  Future<void> _cargarPreferencias() async {
    final modoFerreteria = await PreferencesService.getModoFerreteria();

    final ultimoNumero = await PreferencesService.getUltimoNumeroFactura();

    final rutaLocal = await PreferencesService.getRutaLocal();

    final rutaServidor = await PreferencesService.getRutaServidor();

    final nombreCaja = await PreferencesService.getNombreCaja();

    final printerName = await PreferencesService.getPrinterName();

    final panelesVisibles = await PreferencesService.getPanelesVisibles();

    if (!mounted) return;

    setState(() {
      _modoFerreteria = modoFerreteria;

      _ultimoNumeroFactura = ultimoNumero;

      _rutaGuardadoLocal = rutaLocal;

      _rutaGuardadoServidor = rutaServidor;

      _nombreCaja = nombreCaja;

      _printerName = printerName;

      // Actualizar visibilidad de paneles

      _panelesVisibles.clear();

      _panelesVisibles.addAll(panelesVisibles);
    });
    _sugerirProximoNumeroFacturaSiCorresponde();
  }

  Future<void> _cargarCierreActual() async {
    final hoy = DateTime.now();

    var cierre = await _db.getCierreByDate(hoy);

    if (cierre == null) {
      // Crear nuevo cierre para hoy

      final numeroSesion = await _db.getNextSessionNumber(hoy);

      final id = await _db.insertCierre(CierreCaja(
        fecha: hoy,
        aperturaCaja: 0,
        numeroSesion: numeroSesion,
      ));

      cierre = await _db.getCierre(id);
    }

    if (!mounted) return;
    if (cierre != null) {
      setState(() {
        _cierreActual = cierre;
      });

      await _cargarDatos();
    }
  }

  Future<void> _crearNuevaSesion() async {
    // Evitar sesiones abiertas paralelas que luego se pierden o quedan huérfanas
    if (_cierreActual != null && !_cierreActual!.cerrada) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Primero debe cerrar la sesión actual'),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    // Mostrar diálogo de confirmación con monto de apertura

    final aperturaCajaController = TextEditingController();

    final resultado = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nueva Sesión'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('¿Desea crear una nueva sesión?'),
            const SizedBox(height: 16),
            TextField(
              controller: aperturaCajaController,
              decoration: const InputDecoration(
                labelText: 'Apertura de caja',
                prefixText: '\$ ',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              inputFormatters: [PesoInputFormatter()],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Crear'),
          ),
        ],
      ),
    );

    final aperturaTexto = aperturaCajaController.text;
    aperturaCajaController.dispose();

    if (resultado == true) {
      final apertura = _monto(aperturaTexto);

      final hoy = DateTime.now();

      final numeroSesion = await _db.getNextSessionNumber(hoy);

      final id = await _db.insertCierre(CierreCaja(
        fecha: hoy,
        aperturaCaja: apertura,
        numeroSesion: numeroSesion,
      ));

      final nuevoCierre = await _db.getCierre(id);

      if (!mounted) return;

      if (nuevoCierre != null) {
        setState(() {
          _cierreActual = nuevoCierre;
        });

        await _cargarDatos();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Nueva sesión #$numeroSesion creada')),
        );
      }
    }
  }

  Future<void> _cargarDatos() async {
    if (_cierreActual == null) return;

    final facturas = await _db.getFacturasByCierre(_cierreActual!.id!);

    final boletas = await _db.getBoletasCreditoByCierre(_cierreActual!.id!);

    final pagos = await _db.getPagosByCierre(_cierreActual!.id!);

    final transferencias = await _db.getMovimientosByCierre(_cierreActual!.id!,
        tipo: 'transferencia');

    final cheques =
        await _db.getMovimientosByCierre(_cierreActual!.id!, tipo: 'cheque');

    final depositos =
        await _db.getMovimientosByCierre(_cierreActual!.id!, tipo: 'deposito');

    final notas = await _db.getMovimientosByCierre(_cierreActual!.id!,
        tipo: 'nota_credito');

    final otrosEntrada = await _db.getMovimientosByCierre(_cierreActual!.id!,
        tipo: 'otros_entrada');

    final otrosSalida = await _db.getMovimientosByCierre(_cierreActual!.id!,
        tipo: 'otros_salida');

    final donJose =
        await _db.getMovimientosByCierre(_cierreActual!.id!, tipo: 'don_jose');

    final tarjetas = await _db.getTarjetasByCierre(_cierreActual!.id!);

    if (!mounted) return;

    setState(() {
      _facturas = facturas;

      _boletasCredito = boletas;

      _pagos = pagos;

      _transferencias = transferencias;

      _cheques = cheques;

      _depositos = depositos;

      _notasCredito = notas;

      _otrosEntrada = otrosEntrada;

      _otrosSalida = otrosSalida;

      _donJose = donJose;

      _tarjetas = tarjetas;
    });
  }

  @override
  void dispose() {
    _facturaNumeroController.dispose();
    _facturaContadoController.dispose();
    _facturaCreditoController.dispose();
    _boletaRutController.dispose();
    _boletaMontoController.dispose();
    _pagoRutController.dispose();
    _pagoMontoController.dispose();
    _transferenciaMontoController.dispose();
    _transferenciaNumeroController.dispose();
    _chequeNumeroController.dispose();
    _chequeRutController.dispose();
    _chequeMontoController.dispose();
    _depositoMontoController.dispose();
    _depositoHoraController.dispose();
    _notaNumeroController.dispose();
    _notaMontoController.dispose();
    _otrosMotivoController.dispose();
    _otrosMontoController.dispose();
    _donJoseNumeroController.dispose();
    _donJoseMontoController.dispose();
    _panelListasScrollController.dispose();
    for (final nodo in _focusInicioFormulario.values) {
      nodo.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: _ClockTitle(nombreCaja: _nombreCaja),
        actions: [
          IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), 
            icon: const Icon(Icons.history),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const HistorialCierresScreen(),
                ),
              );
            },
            tooltip: 'Ver Historial',
          ),
          IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), 
            icon: const Icon(Icons.add_circle_outline),
            onPressed:
                _cierreActual?.cerrada == true ? null : _crearNuevaSesion,
            tooltip: 'Nueva Sesión',
          ),
          IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), 
            icon: const Icon(Icons.settings),
            onPressed: _mostrarDialogoConfiguracion,
            tooltip: 'Configuración',
          ),
          IconButton(constraints: const BoxConstraints(minWidth: 48, minHeight: 48), 
            icon: const Icon(Icons.save),
            onPressed: _cierreActual?.cerrada == true
                ? null
                : _mostrarDialogoCerrarDia,
            tooltip: 'Cerrar sesión',
          ),
        ],
      ),
      body: _cierreActual == null
          ? const Center(child: CircularProgressIndicator())
          : LayoutBuilder(
              builder: (context, constraints) {
                return Row(
                  children: [
                    SizedBox(
                      width: constraints.maxWidth * _leftPanelWidth,
                      child: _buildPanelFormularios(),
                    ),
                    GestureDetector(
                      onHorizontalDragUpdate: (details) {
                        setState(() {
                          final newWidth = _leftPanelWidth +
                              (details.delta.dx / constraints.maxWidth);

                          // Limitar entre 10% y 50%

                          _leftPanelWidth = newWidth.clamp(0.127, 0.5);
                        });
                      },
                      child: MouseRegion(
                        cursor: SystemMouseCursors.resizeColumn,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 8,
                              color: Colors.transparent,
                              child: const Center(
                                child: VerticalDivider(
                                  width: 1,
                                  thickness: 1,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: _buildPanelListas(),
                    ),
                  ],
                );
              },
            ),
    );
  }

  void _actualizarEstado(VoidCallback fn) => setState(fn);
}
