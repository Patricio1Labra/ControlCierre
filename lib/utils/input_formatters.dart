import 'package:flutter/services.dart';

class RutInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    // Eliminar todo excepto números y K

    String text = newValue.text.replaceAll(RegExp(r'[^0-9kK]'), '');

    if (text.isEmpty) {
      return newValue.copyWith(text: '');
    }

    // Calcular posición del cursor en texto sin formato

    int cursorPos = newValue.selection.baseOffset;

    String textBeforeCursor = newValue.text.substring(0, cursorPos);

    String cleanTextBeforeCursor =
        textBeforeCursor.replaceAll(RegExp(r'[^0-9kK]'), '');

    int cleanCursorPos = cleanTextBeforeCursor.length;

    // Separar dígito verificador

    String dv = '';

    String numbers = text;

    if (text.length > 1) {
      dv = text[text.length - 1].toUpperCase();

      numbers = text.substring(0, text.length - 1);
    }

    // Formatear números con puntos

    String formatted = '';

    int count = 0;

    for (int i = numbers.length - 1; i >= 0; i--) {
      if (count == 3) {
        formatted = '.$formatted';

        count = 0;
      }

      formatted = numbers[i] + formatted;

      count++;
    }

    // Agregar guión y dígito verificador si existe

    if (dv.isNotEmpty) {
      formatted = '$formatted-$dv';
    }

    // Calcular nueva posición del cursor en texto formateado

    int newCursorPos = 0;

    int charCount = 0;

    for (int i = 0; i < formatted.length && charCount < cleanCursorPos; i++) {
      if (formatted[i] != '.' && formatted[i] != '-') {
        charCount++;
      }

      newCursorPos = i + 1;
    }

    // Asegurar que el cursor no quede después del guión

    if (newCursorPos > 0 && newCursorPos < formatted.length) {
      if (formatted[newCursorPos - 1] == '-') {
        newCursorPos--;
      }
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(
          offset: newCursorPos.clamp(0, formatted.length)),
    );
  }
}

class HoraInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final text = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (text.isEmpty) return newValue.copyWith(text: '');

    String formatted = text;
    if (text.length > 2) {
      formatted = '${text.substring(0, 2)}:${text.substring(2)}';
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: formatted.length),
    );
  }
}

