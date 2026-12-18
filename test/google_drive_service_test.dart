import 'package:flutter_test/flutter_test.dart';
import 'package:control_cierre/services/google_drive_service.dart';

void main() {
  test('escapa comillas simples y barras invertidas en query de Drive', () {
    expect(
      GoogleDriveService.escaparValorQuery(r"Juan's\2026"),
      r"Juan\'s\\2026",
    );
  });
}
