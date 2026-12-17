import 'dart:io';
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
import 'logger_service.dart';
import 'cierre_totales.dart';
import '../utils/formato_moneda.dart' as formato;
import 'pdf_theme.dart';

class PdfService {
  static final _dateFormat = DateFormat('dd/MM/yyyy');
  static final _dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');

  /// Sanea un segmento de ruta para Windows y evita escapes del directorio base.
  static String _safeSegment(String value, {String fallback = 'SinNombre'}) {
    final cleaned = value
        .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1f]'), '_')
        .replaceAll(RegExp(r'\.{2,}'), '_')
        .replaceAll(RegExp(r'[. ]+$'), '')
        .trim();
    return cleaned.isEmpty || cleaned == '.' ? fallback : cleaned;
  }

  static Future<List<String>> generarYGuardarPdf(
    CierreCaja cierre,
    List<Factura> facturas,
    List<BoletaCredito> boletasCredito,
    List<Pago> pagos,
    List<MovimientoSimple> transferencias,
    List<MovimientoSimple> cheques,
    List<MovimientoSimple> depositos,
    List<MovimientoSimple> notasCredito,
    List<MovimientoSimple> otros,
    List<MovimientoSimple> donJose,
    String? rutaLocal,
    String? rutaServidor,
    String nombreCaja,
    List<CorreccionCierre> correcciones,
    List<Tarjeta> tarjetas,
  ) async {
    try {
      await logger.info(
          'PDF', 'Generando PDF para cierre sesión ${cierre.numeroSesion}');

      final pdf = await _generarPdf(
        cierre,
        facturas,
        boletasCredito,
        pagos,
        transferencias,
        cheques,
        depositos,
        notasCredito,
        otros,
        donJose,
        nombreCaja,
        correcciones,
        tarjetas,
      );

      final bytes = await pdf.save();
      await logger.info('PDF', 'PDF generado, tamaño: ${bytes.length} bytes');

      // Crear nombre de archivo con fecha, sesión y sello para no pisar el original
      final fechaStr = DateFormat('yyyy-MM-dd').format(cierre.fecha);
      final sello = DateFormat('HHmmssSSS').format(DateTime.now());
      final nombreArchivo =
          'Cierre_${fechaStr}_Sesion${cierre.numeroSesion}_$sello.pdf';

      // Obtener datos para la estructura de carpetas
      final nombreCajero =
          _safeSegment(cierre.nombreCajero ?? '', fallback: 'SinNombre');
      final anio = cierre.fecha.year.toString();
      final mes = _safeSegment(
          DateFormat('MM_MMMM', 'es_ES').format(cierre.fecha),
          fallback: 'Mes');

      final List<String> rutasGuardadas = [];
      Object? ultimoError;
      StackTrace? ultimoStackTrace;

      Future<void> guardarEn(String base, String etiqueta) async {
        final carpeta =
            '$base${Platform.pathSeparator}$nombreCajero${Platform.pathSeparator}$anio${Platform.pathSeparator}$mes';
        final dir = Directory(carpeta);
        if (!await dir.exists()) {
          await dir.create(recursive: true);
          await logger.info('PDF', 'Carpeta $etiqueta creada: $carpeta');
        }
        final archivo =
            File('$carpeta${Platform.pathSeparator}$nombreArchivo');
        await archivo.writeAsBytes(bytes);
        await logger.logFileOperation('Guardar PDF $etiqueta', archivo.path);
        rutasGuardadas.add(archivo.path);
      }

      // Guardar en ruta local si está configurada (un fallo no impide la del servidor)
      if (rutaLocal != null && rutaLocal.isNotEmpty) {
        try {
          await guardarEn(rutaLocal, 'local');
        } catch (e, st) {
          ultimoError = e;
          ultimoStackTrace = st;
          await logger.warning('PDF', 'Fallo al guardar PDF local',
              error: e);
        }
      }

      // Guardar en ruta servidor si está configurada (un fallo no oculta el guardado local)
      if (rutaServidor != null && rutaServidor.isNotEmpty) {
        try {
          await guardarEn(rutaServidor, 'servidor');
        } catch (e, st) {
          ultimoError = e;
          ultimoStackTrace = st;
          await logger.warning('PDF', 'Fallo al guardar PDF en servidor',
              error: e);
        }
      }

      if (rutasGuardadas.isEmpty && ultimoError != null) {
        Error.throwWithStackTrace(
            ultimoError, ultimoStackTrace ?? StackTrace.current);
      }

      if (rutasGuardadas.isNotEmpty) {
        await logger.info('PDF',
            'PDF guardado exitosamente en ${rutasGuardadas.length} ubicación(es)');
      } else {
        await logger.warning('PDF', 'PDF no guardado: sin rutas configuradas');
      }
      return rutasGuardadas;
    } catch (e, stackTrace) {
      await logger.logFileError('Generar y guardar PDF',
          'Cierre sesión ${cierre.numeroSesion}', e, stackTrace);
      rethrow;
    }
  }

  static Future<pw.Document> _generarPdf(
    CierreCaja cierre,
    List<Factura> facturas,
    List<BoletaCredito> boletasCredito,
    List<Pago> pagos,
    List<MovimientoSimple> transferencias,
    List<MovimientoSimple> cheques,
    List<MovimientoSimple> depositos,
    List<MovimientoSimple> notasCredito,
    List<MovimientoSimple> otros,
    List<MovimientoSimple> donJose,
    String nombreCaja,
    List<CorreccionCierre> correcciones,
    List<Tarjeta> tarjetas,
  ) async {
    final pdf = pw.Document(theme: await PdfTheme.load());

    // Calcular totales por componente (contado y crédito) sobre TODAS las facturas
    final facturasContado = facturas.where((f) => f.esContado).toList();
    final facturasCredito = facturas.where((f) => f.esCredito).toList();

    final otrosEntrada = otros.where((o) => o.tipo == 'otros_entrada').toList();
    final otrosSalida = otros.where((o) => o.tipo == 'otros_salida').toList();
    final totales = CierreTotales.calcular(
      cierre: cierre,
      facturas: facturas,
      boletasCredito: boletasCredito,
      pagos: pagos,
      transferencias: transferencias,
      cheques: cheques,
      depositos: depositos,
      notasCredito: notasCredito,
      tarjetas: tarjetas,
      otrosEntrada: otrosEntrada,
      otrosSalida: otrosSalida,
    );
    final totalFacturasCredito = totales.totalFacturasCredito;
    final totalBoletasCredito = totales.totalBoletasCredito;
    final totalPagos = totales.totalPagos;
    final totalTransferencias = totales.totalTransferencias;
    final totalCheques = totales.totalCheques;
    final totalDepositos = totales.totalDepositos;
    final totalNotasCredito = totales.totalNotasCredito;
    final tarjetasVentaResumen = totales.tarjetasVentaResumen;
    final tarjetasPagoResumen = totales.tarjetasPagoResumen;
    final totalOtrosEntrada = totales.totalOtrosEntrada;
    final totalOtrosSalida = totales.totalOtrosSalida;

    // Separar Don José por tipo (los números se guardan como "Boleta 123"/"Factura 123")
    final donJoseBoletas = donJose
        .where((d) => d.numero?.startsWith('Boleta') ?? false)
        .toList();
    final donJoseFacturas = donJose
        .where((d) => d.numero?.startsWith('Factura') ?? false)
        .toList();

    final ingresosTotales = totales.ingresosTotales;
    final salidasTotales = totales.salidasTotales;
    final total = totales.total;

    // Sección 1: Resumen (MultiPage pagina automáticamente si no cabe)
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        build: (context) => [
          _buildEncabezado('CONTROL DE CIERRE DIARIO', cierre),
          pw.SizedBox(height: 20),
          _buildSeccionResumen(
              cierre, ingresosTotales, salidasTotales, total, nombreCaja),
          pw.SizedBox(height: 20),
          _buildSeccionIngresos(
            totalDepositos,
            totalBoletasCredito,
            totalFacturasCredito,
            totalCheques,
            totalTransferencias,
            totalNotasCredito,
            tarjetasVentaResumen,
            tarjetasPagoResumen,
            cierre.efectivo,
            totalOtrosEntrada,
            otrosEntrada,
          ),
          pw.SizedBox(height: 20),
          _buildSeccionSalidas(
              totalPagos, cierre.aperturaCaja, totalOtrosSalida, otrosSalida),
          if (correcciones.isNotEmpty) ...[
            pw.SizedBox(height: 20),
            _buildSeccionCorrecciones(correcciones),
          ],
        ],
      ),
    );

    // Sección 2: Facturas y Boletas
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        build: (context) => [
          _buildEncabezado('FACTURAS Y BOLETAS', cierre),
          pw.SizedBox(height: 20),
          ..._buildTablaFacturas('FACTURAS CONTADO', facturasContado,
              esContado: true),
          pw.SizedBox(height: 15),
          ..._buildTablaFacturas('FACTURAS CRÉDITO', facturasCredito,
              esContado: false),
          pw.SizedBox(height: 15),
          ..._buildTablaBoletasCredito('BOLETAS CRÉDITO', boletasCredito),
        ],
      ),
    );

    // Sección 3: Pagos y Movimientos
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        build: (context) => [
          _buildEncabezado('PAGOS Y MOVIMIENTOS', cierre),
          pw.SizedBox(height: 20),
          ..._buildTablaPagos('PAGOS', pagos),
          pw.SizedBox(height: 15),
          ..._buildTablaMovimientos('TRANSFERENCIAS', transferencias),
          pw.SizedBox(height: 15),
          ..._buildTablaMovimientos('CHEQUES', cheques),
        ],
      ),
    );

    // Sección 4: Depósitos, Notas y Don José
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.letter,
        build: (context) => [
          _buildEncabezado('DEPÓSITOS, NOTAS Y DON JOSÉ', cierre),
          pw.SizedBox(height: 20),
          ..._buildTablaMovimientos('DEPÓSITOS', depositos),
          pw.SizedBox(height: 15),
          ..._buildTablaMovimientos('NOTAS DE CRÉDITO', notasCredito),
          if (donJose.isNotEmpty) ...[
            pw.SizedBox(height: 15),
            _buildTablaDonJose('DON JOSÉ', donJoseBoletas, donJoseFacturas),
          ],
          pw.SizedBox(height: 40),
          _buildFirmas(),
        ],
      ),
    );

    return pdf;
  }

  static pw.Widget _buildEncabezado(String titulo, CierreCaja cierre) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(
          titulo,
          style:
              const pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
        ),
        pw.Text(
          'Fecha: ${_dateTimeFormat.format(cierre.fecha)}',
          style: const pw.TextStyle(fontSize: 14),
        ),
        if (cierre.nombreCajero != null)
          pw.Text(
            'Cajero: ${cierre.nombreCajero}',
            style: const pw.TextStyle(fontSize: 14),
          ),
        pw.Divider(thickness: 2),
      ],
    );
  }

  static pw.Widget _buildSeccionResumen(
    CierreCaja cierre,
    double ingresosTotales,
    double salidasTotales,
    double total,
    String nombreCaja,
  ) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(width: 2),
      ),
      padding: const pw.EdgeInsets.all(10),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            nombreCaja.isEmpty ? 'RESUMEN' : 'RESUMEN - $nombreCaja',
            style: const pw.TextStyle(
                fontSize: 16, fontWeight: pw.FontWeight.bold),
          ),
          pw.Divider(),
          _buildFilaResumen('Total Ingresos:', ingresosTotales, bold: true),
          _buildFilaResumen('Total Salidas:', salidasTotales, bold: true),
          pw.Divider(),
          _buildFilaResumen('TOTAL:', total, bold: true, fontSize: 14),
        ],
      ),
    );
  }

  static pw.Widget _buildSeccionIngresos(
    double depositos,
    double boletasCredito,
    double facturasCredito,
    double cheques,
    double transferencias,
    double notasCredito,
    double tarjetasPOS,
    double tarjetasPago,
    double efectivo,
    double otrosEntrada,
    List<MovimientoSimple> otrosEntradaDetalle,
  ) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(),
      ),
      padding: const pw.EdgeInsets.all(10),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('INGRESOS',
              style: const pw.TextStyle(
                  fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.Divider(),
          _buildFilaResumen('Depósitos:', depositos),
          _buildFilaResumen('Boletas Crédito:', boletasCredito),
          _buildFilaResumen('Facturas Crédito:', facturasCredito),
          _buildFilaResumen('Cheques:', cheques),
          _buildFilaResumen('Transferencias:', transferencias),
          _buildFilaResumen('Notas de Crédito:', notasCredito),
          _buildFilaResumen('Tarjetas Venta:', tarjetasPOS),
          if (tarjetasPago > 0)
            _buildFilaResumen('Tarjetas Pago:', tarjetasPago),
          _buildFilaResumen('Efectivo:', efectivo),
          if (otrosEntradaDetalle.isNotEmpty) ...[
            _buildFilaResumen('Otros:', otrosEntrada),
            ...otrosEntradaDetalle.map((o) => pw.Padding(
                  padding: const pw.EdgeInsets.only(left: 30),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        o.numero ?? "Sin motivo",
                        style: const pw.TextStyle(
                            fontSize: 10, fontStyle: pw.FontStyle.italic),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(right: 30),
                        child: pw.Text(
                          formato.formatCurrency(o.monto),
                          style: const pw.TextStyle(
                              fontSize: 10, fontStyle: pw.FontStyle.italic),
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }

  static pw.Widget _buildSeccionSalidas(
    double pagos,
    double fondoCaja,
    double otrosSalida,
    List<MovimientoSimple> otrosSalidaDetalle,
  ) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(),
      ),
      padding: const pw.EdgeInsets.all(10),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text('SALIDAS',
              style: const pw.TextStyle(
                  fontSize: 14, fontWeight: pw.FontWeight.bold)),
          pw.Divider(),
          _buildFilaResumen('Pagos:', pagos),
          _buildFilaResumen('Fondo Caja:', fondoCaja),
          if (otrosSalidaDetalle.isNotEmpty) ...[
            _buildFilaResumen('Otros:', otrosSalida),
            ...otrosSalidaDetalle.map((o) => pw.Padding(
                  padding: const pw.EdgeInsets.only(left: 30),
                  child: pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Text(
                        o.numero ?? "Sin motivo",
                        style: const pw.TextStyle(
                            fontSize: 10, fontStyle: pw.FontStyle.italic),
                      ),
                      pw.Padding(
                        padding: const pw.EdgeInsets.only(right: 30),
                        child: pw.Text(
                          formato.formatCurrency(o.monto),
                          style: const pw.TextStyle(
                              fontSize: 10, fontStyle: pw.FontStyle.italic),
                        ),
                      ),
                    ],
                  ),
                )),
          ],
        ],
      ),
    );
  }

  static pw.Widget _buildSeccionCorrecciones(
      List<CorreccionCierre> correcciones) {
    final dateTimeFormat = DateFormat('dd/MM/yyyy HH:mm');
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.orange),
        color: PdfColors.orange50,
      ),
      padding: const pw.EdgeInsets.all(10),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            children: [
              pw.Text(
                '⚠ CORRECCIONES REALIZADAS',
                style: const pw.TextStyle(
                    fontSize: 14,
                    fontWeight: pw.FontWeight.bold,
                    color: PdfColors.orange900),
              ),
            ],
          ),
          pw.SizedBox(height: 8),
          pw.Divider(color: PdfColors.orange300),
          pw.SizedBox(height: 5),
          ...correcciones.map((corr) => pw.Padding(
                padding: const pw.EdgeInsets.only(bottom: 6),
                child: pw.Row(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text('• ', style: const pw.TextStyle(fontSize: 10)),
                    pw.Expanded(
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            corr.descripcion,
                            style: const pw.TextStyle(fontSize: 10),
                          ),
                          pw.Text(
                            dateTimeFormat.format(corr.fechaCorreccion),
                            style: const pw.TextStyle(
                                fontSize: 8, color: PdfColors.grey700),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  static pw.Widget _buildFilaResumen(String label, double valor,
      {bool bold = false, double fontSize = 12}) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label,
            style: pw.TextStyle(
                fontSize: fontSize,
                fontWeight: bold ? pw.FontWeight.bold : null)),
        pw.Text(
          formato.formatCurrency(valor),
          style: pw.TextStyle(
              fontSize: fontSize, fontWeight: bold ? pw.FontWeight.bold : null),
        ),
      ],
    );
  }

  static List<pw.Widget> _buildTablaFacturas(String titulo, List<Factura> items,
      {required bool esContado}) {
    final total = items.fold<double>(
        0, (sum, f) => sum + (esContado ? f.montoContado : f.montoCredito));
    return [
        pw.Text(titulo,
            style: const pw.TextStyle(
                fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 5),
        pw.TableHelper.fromTextArray(
          border: pw.TableBorder.all(),
          headerStyle:
              const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
          cellStyle: const pw.TextStyle(fontSize: 9),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
          cellHeight: 20,
          data: [
            ['N° Factura', 'Fecha', 'Monto'],
            ...items.map((f) => [
                  f.numero,
                  _dateFormat.format(f.fecha),
                  formato.formatCurrency(esContado ? f.montoContado : f.montoCredito),
                ]),
            ['', 'TOTAL:', formato.formatCurrency(total)],
          ],
        ),
    ];
  }

  static List<pw.Widget> _buildTablaBoletasCredito(
      String titulo, List<BoletaCredito> items) {
    final total = items.fold<double>(0, (sum, b) => sum + b.monto);
    return [
        pw.Text(titulo,
            style: const pw.TextStyle(
                fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 5),
        pw.TableHelper.fromTextArray(
          border: pw.TableBorder.all(),
          headerStyle:
              const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
          cellStyle: const pw.TextStyle(fontSize: 9),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
          cellHeight: 20,
          data: [
            ['RUT', 'Fecha', 'Monto'],
            ...items.map((b) => [
                  b.rut,
                  _dateFormat.format(b.fecha),
                  formato.formatCurrency(b.monto),
                ]),
            ['', 'TOTAL:', formato.formatCurrency(total)],
          ],
        ),
    ];
  }

  static List<pw.Widget> _buildTablaPagos(String titulo, List<Pago> items) {
    final total = items.fold<double>(0, (sum, p) => sum + p.monto);
    return [
        pw.Text(titulo,
            style: const pw.TextStyle(
                fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 5),
        pw.TableHelper.fromTextArray(
          border: pw.TableBorder.all(),
          headerStyle:
              const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
          cellStyle: const pw.TextStyle(fontSize: 9),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
          cellHeight: 20,
          data: [
            ['RUT', 'Fecha', 'Monto'],
            ...items.map((p) => [
                  p.rut,
                  _dateFormat.format(p.fecha),
                  formato.formatCurrency(p.monto),
                ]),
            ['', 'TOTAL:', formato.formatCurrency(total)],
          ],
        ),
    ];
  }

  static List<pw.Widget> _buildTablaMovimientos(
      String titulo, List<MovimientoSimple> items) {
    final total = items.fold<double>(0, (sum, m) => sum + m.monto);
    return [
        pw.Text(titulo,
            style: const pw.TextStyle(
                fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 5),
        pw.TableHelper.fromTextArray(
          border: pw.TableBorder.all(),
          headerStyle:
              const pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10),
          cellStyle: const pw.TextStyle(fontSize: 9),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
          cellHeight: 20,
          data: [
            ['Número/RUT', 'Fecha', 'Monto'],
            ...items.map((m) => [
                  m.numero ?? m.rut ?? '-',
                  _dateFormat.format(m.fecha),
                  formato.formatCurrency(m.monto),
                ]),
            ['', 'TOTAL:', formato.formatCurrency(total)],
          ],
        ),
    ];
  }

  static pw.Widget _buildTablaDonJose(String titulo,
      List<MovimientoSimple> boletas, List<MovimientoSimple> facturas) {
    final totalBoletas = boletas.fold<double>(0, (sum, b) => sum + b.monto);
    final totalFacturas = facturas.fold<double>(0, (sum, f) => sum + f.monto);
    final totalGeneral = totalBoletas + totalFacturas;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(titulo,
            style: const pw.TextStyle(
                fontSize: 14, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 5),
        pw.Container(
          decoration: pw.BoxDecoration(
            border: pw.Border.all(),
          ),
          padding: const pw.EdgeInsets.all(8),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Boletas
              if (boletas.isNotEmpty) ...[
                pw.Text('BOLETAS',
                    style: const pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue)),
                pw.SizedBox(height: 5),
                ...boletas.map((b) => pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 2),
                      child: pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(_dateFormat.format(b.fecha),
                              style: const pw.TextStyle(fontSize: 9)),
                          pw.Text(formato.formatCurrency(b.monto),
                              style: const pw.TextStyle(fontSize: 9)),
                        ],
                      ),
                    )),
                pw.Divider(),
                pw.Text('Subtotal Boletas: ${formato.formatCurrency(totalBoletas)}',
                    style: const pw.TextStyle(
                        fontSize: 10, fontStyle: pw.FontStyle.italic)),
                pw.SizedBox(height: 8),
              ],

              // Facturas
              if (facturas.isNotEmpty) ...[
                pw.Text('FACTURAS',
                    style: const pw.TextStyle(
                        fontSize: 12,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.green)),
                pw.SizedBox(height: 5),
                ...facturas.map((f) => pw.Padding(
                      padding: const pw.EdgeInsets.symmetric(vertical: 2),
                      child: pw.Row(
                        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                        children: [
                          pw.Text(_dateFormat.format(f.fecha),
                              style: const pw.TextStyle(fontSize: 9)),
                          pw.Text(formato.formatCurrency(f.monto),
                              style: const pw.TextStyle(fontSize: 9)),
                        ],
                      ),
                    )),
                pw.Divider(),
                pw.Text('Subtotal Facturas: ${formato.formatCurrency(totalFacturas)}',
                    style: const pw.TextStyle(
                        fontSize: 10, fontStyle: pw.FontStyle.italic)),
                pw.SizedBox(height: 8),
              ],

              pw.Divider(thickness: 2),
              pw.Text('TOTAL: ${formato.formatCurrency(totalGeneral)}',
                  style: const pw.TextStyle(
                      fontSize: 12, fontWeight: pw.FontWeight.bold)),
            ],
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildFirmas() {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
      children: [
        pw.Column(
          children: [
            pw.Container(
              width: 200,
              height: 1,
              color: PdfColors.black,
            ),
            pw.SizedBox(height: 5),
            pw.Text('Firma Cajero', style: const pw.TextStyle(fontSize: 10)),
          ],
        ),
        pw.Column(
          children: [
            pw.Container(
              width: 200,
              height: 1,
              color: PdfColors.black,
            ),
            pw.SizedBox(height: 5),
            pw.Text('Firma Supervisor',
                style: const pw.TextStyle(fontSize: 10)),
          ],
        ),
      ],
    );
  }
}
