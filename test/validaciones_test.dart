import 'package:flutter_test/flutter_test.dart';
import 'package:control_cierre/utils/validaciones.dart';

void main() {
  test('RUT válido e inválidos', () {
    expect(validarRut('12.345.678-5'), isTrue);
    expect(validarRut('12345678-5'), isTrue);
    expect(validarRut('0-0'), isFalse);
    expect(validarRut('1-9'), isFalse);
    expect(validarRut('12.345.678-9'), isFalse);
    expect(validarRut(''), isFalse);
  });

  test('Hora HH:mm', () {
    expect(validarHora(''), isTrue);
    expect(validarHora('09:30'), isTrue);
    expect(validarHora('23:59'), isTrue);
    expect(validarHora('99:99'), isFalse);
    expect(validarHora('24:00'), isFalse);
  });
}
