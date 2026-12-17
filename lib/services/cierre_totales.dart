import '../models/boleta_credito.dart';
import '../models/cierre_caja.dart';
import '../models/factura.dart';
import '../models/movimiento_simple.dart';
import '../models/pago.dart';
import '../models/tarjeta.dart';

/// Cálculo único de totales del cierre para PDF y tickets térmicos.
class CierreTotales {
  final double totalFacturasCredito;
  final double totalBoletasCredito;
  final double totalPagos;
  final double totalTransferencias;
  final double totalCheques;
  final double totalDepositos;
  final double totalNotasCredito;
  final double totalTarjetasIndividuales;
  final double totalTarjetas;
  final double tarjetasVentaResumen;
  final double tarjetasPagoResumen;
  final double totalOtrosEntrada;
  final double totalOtrosSalida;
  final double ingresosTotales;
  final double salidasTotales;
  final double total;

  const CierreTotales({
    required this.totalFacturasCredito,
    required this.totalBoletasCredito,
    required this.totalPagos,
    required this.totalTransferencias,
    required this.totalCheques,
    required this.totalDepositos,
    required this.totalNotasCredito,
    required this.totalTarjetasIndividuales,
    required this.totalTarjetas,
    required this.tarjetasVentaResumen,
    required this.tarjetasPagoResumen,
    required this.totalOtrosEntrada,
    required this.totalOtrosSalida,
    required this.ingresosTotales,
    required this.salidasTotales,
    required this.total,
  });

  factory CierreTotales.calcular({
    required CierreCaja cierre,
    required List<Factura> facturas,
    required List<BoletaCredito> boletasCredito,
    required List<Pago> pagos,
    required List<MovimientoSimple> transferencias,
    required List<MovimientoSimple> cheques,
    required List<MovimientoSimple> depositos,
    required List<MovimientoSimple> notasCredito,
    List<Tarjeta> tarjetas = const [],
    List<MovimientoSimple> otrosEntrada = const [],
    List<MovimientoSimple> otrosSalida = const [],
  }) {
    final totalFacturasCredito =
        facturas.fold<double>(0, (sum, f) => sum + f.montoCredito);
    final totalBoletasCredito =
        boletasCredito.fold<double>(0, (sum, b) => sum + b.monto);
    final totalPagos = pagos.fold<double>(0, (sum, p) => sum + p.monto);
    final totalTransferencias =
        transferencias.fold<double>(0, (sum, t) => sum + t.monto);
    final totalCheques = cheques.fold<double>(0, (sum, c) => sum + c.monto);
    final totalDepositos = depositos.fold<double>(0, (sum, d) => sum + d.monto);
    final totalNotasCredito =
        notasCredito.fold<double>(0, (sum, n) => sum + n.monto);
    final totalTarjetasIndividuales =
        tarjetas.fold<double>(0, (sum, t) => sum + t.monto);
    // Si hay tarjetas individuales, usar su total; si no, los valores manuales.
    final totalTarjetas = tarjetas.isNotEmpty
        ? totalTarjetasIndividuales
        : (cierre.tarjetas + cierre.tarjetasPago);
    final tarjetasVentaResumen =
        tarjetas.isNotEmpty ? totalTarjetas : cierre.tarjetas;
    final tarjetasPagoResumen =
        tarjetas.isNotEmpty ? 0.0 : cierre.tarjetasPago;
    final totalOtrosEntrada =
        otrosEntrada.fold<double>(0, (sum, o) => sum + o.monto);
    final totalOtrosSalida =
        otrosSalida.fold<double>(0, (sum, o) => sum + o.monto);

    final ingresosTotales = totalDepositos +
        totalBoletasCredito +
        totalFacturasCredito +
        totalCheques +
        totalTransferencias +
        totalNotasCredito +
        totalTarjetas +
        cierre.efectivo +
        totalOtrosEntrada;
    final salidasTotales = totalPagos + cierre.aperturaCaja + totalOtrosSalida;
    final total = ingresosTotales - salidasTotales;

    return CierreTotales(
      totalFacturasCredito: totalFacturasCredito,
      totalBoletasCredito: totalBoletasCredito,
      totalPagos: totalPagos,
      totalTransferencias: totalTransferencias,
      totalCheques: totalCheques,
      totalDepositos: totalDepositos,
      totalNotasCredito: totalNotasCredito,
      totalTarjetasIndividuales: totalTarjetasIndividuales,
      totalTarjetas: totalTarjetas,
      tarjetasVentaResumen: tarjetasVentaResumen,
      tarjetasPagoResumen: tarjetasPagoResumen,
      totalOtrosEntrada: totalOtrosEntrada,
      totalOtrosSalida: totalOtrosSalida,
      ingresosTotales: ingresosTotales,
      salidasTotales: salidasTotales,
      total: total,
    );
  }
}
