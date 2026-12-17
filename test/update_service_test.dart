import 'package:flutter_test/flutter_test.dart';
import 'package:control_cierre/services/update_service.dart';

void main() {
  test('comparación de versiones', () {
    expect(UpdateService.isNewerVersion('1.0.10', '1.0.9'), isTrue);
    expect(UpdateService.isNewerVersion('v2.0.0', '1.9.9'), isTrue);
    expect(UpdateService.isNewerVersion('1.0.9', '1.0.9'), isFalse);
    expect(UpdateService.isNewerVersion('1.0.8', '1.0.9'), isFalse);
  });

  test('selección de asset Windows', () {
    final assets = [
      {'name': 'ControlCierre-1.0.0-windows.zip', 'browser_download_url': 'a'},
      {'name': 'ControlCierre-1.0.0-linux.zip', 'browser_download_url': 'b'},
    ];
    expect(UpdateService.findWindowsAsset(assets)?['name'],
        'ControlCierre-1.0.0-windows.zip');
    expect(UpdateService.findWindowsAsset([]), isNull);
  });

  test('rutas ZIP seguras y zip-slip rechazado', () {
    expect(UpdateService.normalizeZipEntryPath('app/data/x.txt'), 'app/data/x.txt');
    expect(UpdateService.normalizeZipEntryPath(r'app\\data\\x.txt'), 'app/data/x.txt');
    expect(() => UpdateService.normalizeZipEntryPath('../evil.txt'),
        throwsFormatException);
    expect(() => UpdateService.normalizeZipEntryPath('/etc/passwd'),
        throwsFormatException);
    expect(() => UpdateService.normalizeZipEntryPath(r'C:\evil.txt'),
        throwsFormatException);
  });
}
