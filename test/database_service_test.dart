import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:control_cierre/models/cierre_caja.dart';
import 'package:control_cierre/models/correccion_cierre.dart';
import 'package:control_cierre/models/factura.dart';
import 'package:control_cierre/services/database_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final db = DatabaseService.instance;
  late Directory tempDir;
  late String dbPath;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('ctrl_cierre_db_');
    dbPath = '${tempDir.path}/test.db';
    await db.abrirEnRutaParaPruebas(dbPath);
  });

  tearDown(() async {
    await db.close();
    tempDir.deleteSync(recursive: true);
  });

  test('configuración de impresión tiene id y se actualiza', () async {
    final config = await db.getConfiguracionImpresion();
    expect(config.id, isNotNull);
    final actualizada = config.copyWith(
      impresoraNombre: 'POS-58',
      usarImpresoraPorDefecto: false,
      imprimirFacturasMixtas: false,
    );
    expect(await db.updateConfiguracionImpresion(actualizada), 1);
    final leida = await db.getConfiguracionImpresion();
    expect(leida.impresoraNombre, 'POS-58');
    expect(leida.usarImpresoraPorDefecto, false);
    expect(leida.imprimirFacturasMixtas, false);

    expect(
      await db.updateConfiguracionImpresion(leida.copyWith(clearImpresoraNombre: true)),
      1,
    );
    expect((await db.getConfiguracionImpresion()).impresoraNombre, isNull);
  });

  test('ejecutarAtomico inserta documento y corrección, y revierte si falla', () async {
    final cierreId = await db.insertCierre(CierreCaja(
      fecha: DateTime(2026, 1, 15),
      aperturaCaja: 0,
      efectivo: 100,
    ));

    await db.ejecutarAtomico(
      (txn) => txn.insert(
        'facturas',
        Factura(
          cierreId: cierreId,
          numero: '100',
          montoContado: 1000,
          fecha: DateTime(2026, 1, 15),
        ).toMap(),
      ),
      correccion: CorreccionCierre(
        cierreId: cierreId,
        fechaCorreccion: DateTime(2026, 1, 15, 10),
        tipoDocumento: 'Factura',
        numeroDocumento: '100',
        campoModificado: 'agregado',
        valorNuevo: '\$1.000',
        descripcion: 'Agregada Factura #100',
      ),
    );

    var facturas = await db.getFacturasByCierre(cierreId);
    expect(facturas, hasLength(1));
    expect(await db.getCorreccionesByCierre(cierreId), hasLength(1));

    await expectLater(
      db.ejecutarAtomico(
        (txn) async {
          await txn.update('facturas', {'monto': 999},
              where: 'id = ?', whereArgs: [facturas.first.id]);
          throw Exception('fallo simulado');
        },
        correccion: CorreccionCierre(
          cierreId: cierreId,
          fechaCorreccion: DateTime(2026, 1, 15, 11),
          tipoDocumento: 'Factura',
          numeroDocumento: '100',
          campoModificado: 'monto',
          descripcion: 'No debe persistir',
        ),
      ),
      throwsException,
    );

    facturas = await db.getFacturasByCierre(cierreId);
    expect(facturas.single.montoContado, 1000);
    expect(await db.getCorreccionesByCierre(cierreId), hasLength(1));
  });

  test('guardarEdicionCierre actualiza cierre y correcciones en una transacción', () async {
    final cierreId = await db.insertCierre(CierreCaja(
      fecha: DateTime(2026, 1, 15),
      aperturaCaja: 0,
      efectivo: 100,
    ));
    final original = (await db.getCierre(cierreId))!;

    await db.guardarEdicionCierre(
      original.copyWith(efectivo: 250),
      [
        CorreccionCierre(
          cierreId: cierreId,
          fechaCorreccion: DateTime(2026, 1, 15, 12),
          tipoDocumento: 'Cierre',
          campoModificado: 'efectivo',
          valorAnterior: '\$100',
          valorNuevo: '\$250',
          descripcion: 'Efectivo corregido',
        ),
      ],
    );

    expect((await db.getCierre(cierreId))!.efectivo, 250);
    expect(await db.getCorreccionesByCierre(cierreId), hasLength(1));
  });

  test('close resetea la conexión y permite reabrir', () async {
    await db.close();
    await db.abrirEnRutaParaPruebas(dbPath);
    expect((await db.getConfiguracionImpresion()).id, isNotNull);
  });
}
