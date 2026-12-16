import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:control_cierre/models/boleta_credito.dart';
import 'package:control_cierre/models/cierre_caja.dart';
import 'package:control_cierre/models/correccion_cierre.dart';
import 'package:control_cierre/models/factura.dart';
import 'package:control_cierre/models/movimiento_simple.dart';
import 'package:control_cierre/models/pago.dart';
import 'package:control_cierre/services/pdf_service.dart';
import 'package:control_cierre/services/thermal_print_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await initializeDateFormatting('es_ES');
  });

  final cierre = CierreCaja(
    id: 1,
    fecha: DateTime(2026, 1, 15),
    numeroSesion: 1,
    nombreCajero: 'Juan Pérez',
    aperturaCaja: 100000,
    efectivo: 50000,
  );
  final correcciones = [
    CorreccionCierre(
      cierreId: 1,
      fechaCorreccion: DateTime(2026, 1, 15, 20, 30),
      tipoDocumento: 'Factura',
      numeroDocumento: '1',
      campoModificado: 'monto',
      valorAnterior: '\$1.000',
      valorNuevo: '\$2.000',
      descripcion: 'Corrección Factura #1: antes \$1.000, ahora \$2.000',
    ),
  ];
  final facturas = List.generate(
    60,
    (i) => Factura(
      cierreId: 1,
      numero: '${i + 1}',
      montoContado: 1000,
      montoCredito: 0,
      fecha: DateTime(2026, 1, 15),
    ),
  );
  final donJose = [
    MovimientoSimple(
      cierreId: 1,
      tipo: 'don_jose',
      numero: 'Boleta 123',
      monto: 5000,
      fecha: DateTime(2026, 1, 15),
    ),
    MovimientoSimple(
      cierreId: 1,
      tipo: 'don_jose',
      numero: 'Factura 456',
      monto: 7000,
      fecha: DateTime(2026, 1, 15),
    ),
  ];

  test('PDF con correcciones Unicode y muchas filas pagina correctamente',
      () async {
    final dir = await Directory.systemTemp.createTemp('pdf_test_');
    addTearDown(() => dir.delete(recursive: true));

    final rutas = await PdfService.generarYGuardarPdf(
      cierre,
      facturas,
      const <BoletaCredito>[],
      const <Pago>[],
      const <MovimientoSimple>[],
      const <MovimientoSimple>[],
      const <MovimientoSimple>[],
      const <MovimientoSimple>[],
      const <MovimientoSimple>[],
      donJose,
      dir.path,
      null,
      'Caja 1',
      correcciones,
      const [],
    );

    expect(rutas, hasLength(1));
    final bytes = await File(rutas.first).readAsBytes();
    expect(bytes.length, greaterThan(1000));

    // 4 secciones fijas + paginación extra por las 60 facturas (>= 5 páginas)
    final contenido = latin1.decode(bytes, allowInvalid: true);
    final paginas = RegExp(r'/Type\s*/Page\b').allMatches(contenido).length;
    expect(paginas, greaterThanOrEqualTo(5));
  });

  test('Ticket térmico de resumen con correcciones (⚠ y •) se genera', () async {
    final resumen = await ThermalPrintService.generarTicketResumen(
      cierre,
      facturas,
      const <BoletaCredito>[],
      const <Pago>[],
      const <MovimientoSimple>[],
      const <MovimientoSimple>[],
      const <MovimientoSimple>[],
      const <MovimientoSimple>[],
      'Caja 1',
      correcciones,
      const [],
      const <MovimientoSimple>[],
      const <MovimientoSimple>[],
    );
    final bytes = await resumen.save();
    expect(bytes.length, greaterThan(500));
  });
}
