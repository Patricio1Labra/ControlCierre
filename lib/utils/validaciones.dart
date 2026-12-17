/// Validaciones de entrada compartidas entre pantallas.
bool validarRut(String rut) {
  final rutLimpio = rut.replaceAll('.', '').replaceAll('-', '');
  if (rutLimpio.length < 2) return false;
  final dv = rutLimpio[rutLimpio.length - 1].toUpperCase();
  final numero = rutLimpio.substring(0, rutLimpio.length - 1);
  final numeroInt = int.tryParse(numero);
  if (numeroInt == null || numeroInt <= 0 || numero.length < 2) return false;

  var suma = 0;
  var multiplicador = 2;
  for (var i = numero.length - 1; i >= 0; i--) {
    suma += int.parse(numero[i]) * multiplicador;
    multiplicador = multiplicador == 7 ? 2 : multiplicador + 1;
  }
  final resto = suma % 11;
  final dvCalculado = resto == 0
      ? '0'
      : resto == 1
          ? 'K'
          : (11 - resto).toString();
  return dv == dvCalculado;
}

/// Hora opcional en formato HH:mm (24 horas).
bool validarHora(String hora) {
  if (hora.isEmpty) return true;
  return RegExp(r'^([01]?\d|2[0-3]):[0-5]\d$').hasMatch(hora);
}
