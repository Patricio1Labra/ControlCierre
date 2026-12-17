import 'package:flutter_test/flutter_test.dart';
import 'package:control_cierre/services/logger_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('sanitiza secretos y RUT en logs', () {
    final l = LoggerService();
    final salida = l.sanitizeForLog(
        'client_secret=abc123 access_token=xyz RUT 12.345.678-5 Client ID: SECRETO');
    expect(salida, isNot(contains('abc123')));
    expect(salida, isNot(contains('xyz')));
    expect(salida, isNot(contains('12.345.678-5')));
    expect(salida, isNot(contains('SECRETO')));
  });

  test('registrar antes de initialize no se cuelga', () async {
    await logger
        .info('Test', 'mensaje previo a inicialización')
        .timeout(const Duration(seconds: 3));
  });
}
