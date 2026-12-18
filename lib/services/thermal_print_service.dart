import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import '../models/cierre_caja.dart';
import '../models/factura.dart';
import '../models/boleta_credito.dart';
import '../models/pago.dart';
import '../models/movimiento_simple.dart';
import '../models/correccion_cierre.dart';
import '../models/tarjeta.dart';
import '../models/configuracion_impresion.dart';
import 'logger_service.dart';
import 'cierre_totales.dart';
import '../utils/formato_moneda.dart' as formato;
import 'pdf_theme.dart';


part 'thermal_print_tickets.dart';

class ThermalPrintService {
  static Future<pw.Document> generarTicketResumen(
    CierreCaja cierre,
    List<Factura> facturas,
    List<BoletaCredito> boletasCredito,
    List<Pago> pagos,
    List<MovimientoSimple> transferencias,
    List<MovimientoSimple> cheques,
    List<MovimientoSimple> depositos,
    List<MovimientoSimple> notasCredito,
    String nombreCaja,
    List<CorreccionCierre> correcciones,
    List<Tarjeta> tarjetas,
    List<MovimientoSimple> otrosEntrada,
    List<MovimientoSimple> otrosSalida,
  ) =>
      _generarTicketResumen(
        cierre,
        facturas,
        boletasCredito,
        pagos,
        transferencias,
        cheques,
        depositos,
        notasCredito,
        nombreCaja,
        correcciones,
        tarjetas,
        otrosEntrada,
        otrosSalida,
      );

  static Future<pw.Document> generarTicketFacturasContado(
    CierreCaja cierre,
    List<Factura> facturas,
    String nombreCaja,
  ) =>
      _generarTicketFacturasContado(cierre, facturas, nombreCaja);

  static Future<pw.Document> generarTicketFacturasCredito(
    CierreCaja cierre,
    List<Factura> facturas,
    String nombreCaja,
  ) =>
      _generarTicketFacturasCredito(cierre, facturas, nombreCaja);

  static Future<pw.Document> generarTicketEntrega(
    CierreCaja cierre,
    List<Factura> facturas,
    List<BoletaCredito> boletasCredito,
    List<Pago> pagos,
    List<MovimientoSimple> transferencias,
    List<MovimientoSimple> cheques,
    List<MovimientoSimple> depositos,
    List<MovimientoSimple> notasCredito,
    List<Tarjeta> tarjetas,
    String nombreCaja,
    List<MovimientoSimple> otrosEntrada,
    List<MovimientoSimple> otrosSalida,
  ) =>
      _generarTicketEntrega(
        cierre,
        facturas,
        boletasCredito,
        pagos,
        transferencias,
        cheques,
        depositos,
        notasCredito,
        tarjetas,
        nombreCaja,
        otrosEntrada,
        otrosSalida,
      );

  static Future<pw.Document> generarTicketDonJose(
    CierreCaja cierre,
    List<MovimientoSimple> donJose,
    String nombreCaja,
  ) =>
      _generarTicketDonJose(cierre, donJose, nombreCaja);

  static Future<List<pw.Document>> generarTodosLosDocumentos({
    required CierreCaja cierre,
    required List<Factura> facturas,
    required List<BoletaCredito> boletasCredito,
    required List<Pago> pagos,
    required List<MovimientoSimple> transferencias,
    required List<MovimientoSimple> cheques,
    required List<MovimientoSimple> depositos,
    required List<MovimientoSimple> notasCredito,
    required String nombreCaja,
    List<CorreccionCierre> correcciones = const [],
    List<Tarjeta> tarjetas = const [],
    List<MovimientoSimple> donJose = const [],
    List<MovimientoSimple> otrosEntrada = const [],
    List<MovimientoSimple> otrosSalida = const [],
    bool mostrarCorrecciones = true,
    ConfiguracionImpresion? configuracion,
  }) =>
      _generarTodosLosDocumentos(
        cierre: cierre,
        facturas: facturas,
        boletasCredito: boletasCredito,
        pagos: pagos,
        transferencias: transferencias,
        cheques: cheques,
        depositos: depositos,
        notasCredito: notasCredito,
        nombreCaja: nombreCaja,
        correcciones: correcciones,
        tarjetas: tarjetas,
        donJose: donJose,
        otrosEntrada: otrosEntrada,
        otrosSalida: otrosSalida,
        mostrarCorrecciones: mostrarCorrecciones,
        configuracion: configuracion,
      );
}
