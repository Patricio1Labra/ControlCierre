import 'package:flutter_test/flutter_test.dart';
import 'package:control_cierre/models/boleta_credito.dart';
import 'package:control_cierre/models/cierre_caja.dart';
import 'package:control_cierre/models/factura.dart';
import 'package:control_cierre/models/movimiento_simple.dart';
import 'package:control_cierre/models/pago.dart';
import 'package:control_cierre/models/tarjeta.dart';
import 'package:control_cierre/services/cierre_totales.dart';

void main() {
  test('totales usan tarjetas individuales cuando existen', () {
    final cierre = CierreCaja(
      fecha: DateTime(2026, 1, 1),
      aperturaCaja: 100000,
      efectivo: 50000,
      tarjetas: 999999,
      tarjetasPago: 888888,
    );
    final totales = CierreTotales.calcular(
      cierre: cierre,
      facturas: [
        Factura(
          cierreId: 1,
          numero: '1',
          montoContado: 10000,
          montoCredito: 5000,
          fecha: DateTime(2026),
        ),
      ],
      boletasCredito: [
        BoletaCredito(cierreId: 1, rut: '1-9', monto: 20000, fecha: DateTime(2026)),
      ],
      pagos: [Pago(cierreId: 1, rut: '1-9', monto: 30000, fecha: DateTime(2026))],
      transferencias: const <MovimientoSimple>[],
      cheques: const <MovimientoSimple>[],
      depositos: const <MovimientoSimple>[],
      notasCredito: const <MovimientoSimple>[],
      tarjetas: [
        Tarjeta(cierreId: 1, numero: 'POS', monto: 40000, fecha: DateTime(2026)),
      ],
    );

    expect(totales.totalTarjetas, 40000);
    expect(totales.tarjetasVentaResumen, 40000);
    expect(totales.tarjetasPagoResumen, 0);
    expect(totales.ingresosTotales, 5000 + 20000 + 40000 + 50000);
    expect(totales.salidasTotales, 30000 + 100000);
    expect(totales.total, totales.ingresosTotales - totales.salidasTotales);
  });

  test('sin tarjetas individuales usa tarjetas manuales', () {
    final cierre = CierreCaja(
      fecha: DateTime(2026, 1, 1),
      aperturaCaja: 0,
      efectivo: 0,
      tarjetas: 15000,
      tarjetasPago: 5000,
    );
    final totales = CierreTotales.calcular(
      cierre: cierre,
      facturas: const [],
      boletasCredito: const [],
      pagos: const [],
      transferencias: const [],
      cheques: const [],
      depositos: const [],
      notasCredito: const [],
    );
    expect(totales.totalTarjetas, 20000);
    expect(totales.tarjetasVentaResumen, 15000);
    expect(totales.tarjetasPagoResumen, 5000);
  });
}
