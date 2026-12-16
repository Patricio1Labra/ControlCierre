import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/widgets.dart' as pw;

/// Fuente Unicode (DejaVu Sans) compartida por todos los documentos PDF.
/// La fuente por defecto de `pdf` solo soporta Latin-1 y falla con
/// caracteres como '⚠' o '•'.
class PdfTheme {
  static pw.ThemeData? _cached;

  static Future<pw.ThemeData> load() async {
    if (_cached != null) return _cached!;
    final data = await rootBundle.load('assets/fonts/DejaVuSans.ttf');
    final font = pw.Font.ttf(data);
    _cached = pw.ThemeData.withFont(
      base: font,
      bold: font,
      italic: font,
      boldItalic: font,
    );
    return _cached!;
  }
}
