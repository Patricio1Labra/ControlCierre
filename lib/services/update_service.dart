import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:archive/archive.dart';

class UpdateService {
  static const String githubRepo = 'Patricio1Labra/ControlCierre';
  static const String currentVersion =
      '1.0.9'; // Debe coincidir con pubspec.yaml

  /// Verifica si hay una nueva versión disponible en GitHub.
  /// Lanza excepción si falla la red o la respuesta, para no confundir con "al día".
  static Future<UpdateInfo?> checkForUpdates() async {
    final url =
        Uri.parse('https://api.github.com/repos/$githubRepo/releases/latest');
    final response = await http.get(url);

    if (response.statusCode != 200) {
      throw Exception('GitHub respondió ${response.statusCode}');
    }

    final data = json.decode(response.body);
    final latestVersion = data['tag_name'] as String;
    final asset = _findWindowsAsset(data['assets'] as List);

    if (asset == null) return null;

    final downloadUrl = asset['browser_download_url'] as String;
    final digest = asset['digest'] as String?;
    final sha256 = digest != null && digest.startsWith('sha256:')
        ? digest.substring('sha256:'.length)
        : null;

    if (_isNewerVersion(latestVersion, currentVersion)) {
      return UpdateInfo(
        version: latestVersion,
        downloadUrl: downloadUrl,
        sha256: sha256,
        releaseNotes: data['body'] as String? ?? '',
        publishedAt: DateTime.parse(data['published_at'] as String),
      );
    }
    return null;
  }

  /// Busca el asset .zip de Windows en el release
  static Map<String, dynamic>? _findWindowsAsset(List assets) {
    for (final asset in assets) {
      final map = asset as Map<String, dynamic>;
      final name = (map['name'] as String).toLowerCase();
      if (name.endsWith('.zip') && name.contains('windows')) {
        return map;
      }
    }
    return null;
  }

  /// Compara versiones (formato: v1.0.0 o 1.0.0). Tolera tags raros.
  static bool _isNewerVersion(String latest, String current) {
    List<int> parse(String v) => v
        .replaceFirst(RegExp(r'^v'), '')
        .split(RegExp(r'[.+-]'))
        .take(3)
        .map((e) => int.tryParse(e) ?? 0)
        .toList();

    final latestParts = parse(latest);
    final currentParts = parse(current);

    for (int i = 0; i < 3; i++) {
      final l = i < latestParts.length ? latestParts[i] : 0;
      final c = i < currentParts.length ? currentParts[i] : 0;
      if (l != c) return l > c;
    }
    return false;
  }

  /// Descarga el archivo ZIP de actualización reportando progreso y verificando hash.
  static Future<File?> downloadUpdate(
    String downloadUrl,
    Function(double)? onProgress, {
    String? expectedSha256,
  }) async {
    try {
      final client = http.Client();
      try {
        final request = http.Request('GET', Uri.parse(downloadUrl));
        final response = await client.send(request);
        if (response.statusCode != 200) return null;

        final total = response.contentLength ?? 0;
        final bytes = <int>[];
        await for (final chunk in response.stream) {
          bytes.addAll(chunk);
          if (total > 0 && onProgress != null) {
            onProgress(bytes.length / total);
          }
        }
        if (onProgress != null) onProgress(1.0);

        if (expectedSha256 != null && expectedSha256.isNotEmpty) {
          final actual = sha256.convert(bytes).toString();
          if (actual.toLowerCase() != expectedSha256.toLowerCase()) {
            return null;
          }
        }

        final tempDir = await getTemporaryDirectory();
        final zipFile = File('${tempDir.path}/update.zip');
        await zipFile.writeAsBytes(bytes);
        return zipFile;
      } finally {
        client.close();
      }
    } catch (e) {
      return null;
    }
  }

  /// Abre el navegador en la página de releases
  static Future<void> openReleasesPage() async {
    final url = Uri.parse('https://github.com/$githubRepo/releases/latest');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  /// Instala la actualización (extrae el ZIP y reemplaza todos los archivos)
  static Future<bool> installUpdate(File zipFile) async {
    try {
      final currentExePath = Platform.resolvedExecutable;
      final currentExeName = p.basename(currentExePath);
      final currentDir = File(currentExePath).parent.path;

      // Extraer el ZIP a un directorio temporal
      final tempDir = await getTemporaryDirectory();
      final extractDir = Directory('${tempDir.path}/update_extract');
      if (await extractDir.exists()) {
        await extractDir.delete(recursive: true);
      }
      await extractDir.create(recursive: true);

      // Leer y extraer el archivo ZIP validando rutas (evita ZIP slip)
      final bytes = await zipFile.readAsBytes();
      final archive = ZipDecoder().decodeBytes(bytes);

      for (final file in archive) {
        final rawName = file.name.replaceAll('\\', '/');
        final normalized = p.posix.normalize(rawName);
        if (normalized.startsWith('/') ||
            RegExp(r'^[A-Za-z]:').hasMatch(rawName) ||
            normalized == '..' ||
            normalized.startsWith('../') ||
            normalized.split('/').contains('..')) {
          throw const FormatException('Ruta insegura en el ZIP');
        }
        final outputPath = p.join(extractDir.path, normalized);
        if (!p.isWithin(extractDir.path, outputPath) &&
            outputPath != extractDir.path) {
          throw const FormatException('Ruta fuera del directorio de extracción');
        }
        if (file.isFile) {
          final data = file.content as List<int>;
          final outputFile = File(outputPath);
          await outputFile.create(recursive: true);
          await outputFile.writeAsBytes(data);
        } else {
          await Directory(outputPath).create(recursive: true);
        }
      }

      // Batch: respalda el exe, copia sin borrar data y restaura si falla
      final batchScript = '''
@echo off
echo Actualizando Control de Cierre...

timeout /t 1 /nobreak > nul
taskkill /F /IM "$currentExeName" 2>nul
timeout /t 2 /nobreak > nul

if exist "$currentExePath" copy /Y "$currentExePath" "$currentExePath.bak" >nul

xcopy /E /Y /I "${extractDir.path}\\*" "$currentDir\\"
if errorlevel 1 (
  if exist "$currentExePath.bak" move /Y "$currentExePath.bak" "$currentExePath" >nul
  start "" "$currentExePath"
  exit /b 1
)

del /f /q "$currentExePath.bak" 2>nul
start "" "$currentExePath"

timeout /t 2 /nobreak > nul
rd /s /q "${extractDir.path}" 2>nul
del /f /q "${zipFile.path}" 2>nul
del "%~f0"
''';

      final batchFile = File('${tempDir.path}/update.bat');
      await batchFile.writeAsString(batchScript);

      await Process.start(
        'cmd.exe',
        ['/c', batchFile.path],
        mode: ProcessStartMode.detached,
        workingDirectory: currentDir,
      );

      return true;
    } catch (e) {
      return false;
    }
  }
}

class UpdateInfo {
  final String version;
  final String downloadUrl;
  final String? sha256;
  final String releaseNotes;
  final DateTime publishedAt;

  UpdateInfo({
    required this.version,
    required this.downloadUrl,
    this.sha256,
    required this.releaseNotes,
    required this.publishedAt,
  });
}
