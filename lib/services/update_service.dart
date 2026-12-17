import 'dart:convert';
import 'dart:io';
import 'package:crypto/crypto.dart';
import 'package:http/http.dart' as http;
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:archive/archive.dart';

class UpdateService {
  static const String githubRepo = 'Patricio1Labra/ControlCierre';
  /// Obtiene la versión instalada desde los metadatos de la plataforma.
  static Future<String> getCurrentVersion() async {
    final info = await PackageInfo.fromPlatform();
    return info.version;
  }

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

    final currentVersion = await getCurrentVersion();
    if (!isNewerVersion(latestVersion, currentVersion)) return null;

    final asset = findWindowsAsset(data['assets'] as List);
    if (asset == null) {
      throw Exception(
          'El release $latestVersion no incluye instalador Windows (.zip)');
    }

    final downloadUrl = asset['browser_download_url'] as String?;
    final digest = asset['digest'] as String?;
    if (digest == null ||
        !digest.startsWith('sha256:') ||
        digest.length <= 'sha256:'.length) {
      throw Exception(
          'El release $latestVersion no incluye hash SHA-256 (digest) verificable');
    }
    if (downloadUrl == null) {
      throw Exception('El asset de Windows no tiene URL de descarga');
    }

    return UpdateInfo(
      version: latestVersion,
      downloadUrl: downloadUrl,
      sha256: digest.substring('sha256:'.length),
      releaseNotes: data['body'] as String? ?? '',
      publishedAt: DateTime.parse(data['published_at'] as String),
    );
  }

  /// Busca el asset .zip de Windows en el release
  static Map<String, dynamic>? findWindowsAsset(List assets) {
    Map<String, dynamic>? fallback;
    for (final asset in assets) {
      final map = asset as Map<String, dynamic>;
      final name = (map['name'] as String? ?? '').toLowerCase();
      if (!name.endsWith('.zip')) continue;
      if (name.contains('windows') || name.contains('win')) return map;
      fallback ??= map;
    }
    return fallback;
  }

  /// Compara versiones (formato: v1.0.0 o 1.0.0). Tolera tags raros.
  static bool isNewerVersion(String latest, String current) {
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
    if (expectedSha256 == null || expectedSha256.isEmpty) return null;

    final tempDir = await getTemporaryDirectory();
    final zipFile = File('${tempDir.path}/update.zip');
    final client = http.Client();
    IOSink? sink;
    try {
      final request = http.Request('GET', Uri.parse(downloadUrl));
      final response = await client.send(request);
      if (response.statusCode != 200) return null;

      await zipFile.parent.create(recursive: true);
      sink = zipFile.openWrite();
      final total = response.contentLength ?? 0;
      var received = 0;
      final digestSink = _DigestSink();
      final hashSink = sha256.startChunkedConversion(digestSink);

      await for (final chunk in response.stream) {
        sink.add(chunk);
        hashSink.add(chunk);
        received += chunk.length;
        if (total > 0 && onProgress != null) {
          onProgress(received / total);
        }
      }
      await sink.flush();
      await sink.close();
      sink = null;
      hashSink.close();

      if (digestSink.value.toString().toLowerCase() !=
          expectedSha256.toLowerCase()) {
        await zipFile.delete();
        return null;
      }

      if (onProgress != null) onProgress(1.0);
      return zipFile;
    } catch (e) {
      try {
        await sink?.close();
      } catch (_) {}
      try {
        if (await zipFile.exists()) await zipFile.delete();
      } catch (_) {}
      return null;
    } finally {
      client.close();
    }
  }

  /// Abre el navegador en la página de releases
  static Future<void> openReleasesPage() async {
    final url = Uri.parse('https://github.com/$githubRepo/releases/latest');
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    }
  }

  /// Normaliza y valida una entrada del ZIP (evita zip-slip).
  static String normalizeZipEntryPath(String rawName) {
    final raw = rawName.replaceAll('\\', '/');
    final normalized = p.posix.normalize(raw);
    if (normalized.startsWith('/') ||
        RegExp(r'^[A-Za-z]:').hasMatch(raw) ||
        normalized == '..' ||
        normalized.startsWith('../') ||
        normalized.split('/').contains('..')) {
      throw const FormatException('Ruta insegura en el ZIP');
    }
    return normalized;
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
        final normalized = normalizeZipEntryPath(file.name);
        final outputPath = p.join(extractDir.path, normalized);
        if (file.isFile) {
          final data = file.content as List<int>;
          final outputFile = File(outputPath);
          await outputFile.create(recursive: true);
          await outputFile.writeAsBytes(data);
        } else {
          await Directory(outputPath).create(recursive: true);
        }
      }

      // Batch: respalda toda la instalación, copia y restaura si falla
      final backupDir = Directory('${tempDir.path}/update_backup');
      if (await backupDir.exists()) {
        await backupDir.delete(recursive: true);
      }
      final batchScript = '''
@echo off
echo Actualizando Control de Cierre...

timeout /t 1 /nobreak > nul
taskkill /F /IM "$currentExeName" 2>nul
timeout /t 2 /nobreak > nul

if exist "${backupDir.path}" rd /s /q "${backupDir.path}"
xcopy /E /Y /I "$currentDir\\*" "${backupDir.path}" >nul
if errorlevel 1 (
  echo No se pudo respaldar la instalacion
  start "" "$currentExePath"
  exit /b 1
)

robocopy "${extractDir.path}" "$currentDir" /E /NFL /NDL /NJH /NJS /NP >nul
if errorlevel 8 (
  robocopy "${backupDir.path}" "$currentDir" /MIR /NFL /NDL /NJH /NJS /NP >nul
  start "" "$currentExePath"
  exit /b 1
)

start "" "$currentExePath"

timeout /t 2 /nobreak > nul
rd /s /q "${extractDir.path}" 2>nul
rd /s /q "${backupDir.path}" 2>nul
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

class _DigestSink implements Sink<Digest> {
  Digest? _value;
  Digest get value => _value!;

  @override
  void add(Digest data) {
    _value = data;
  }

  @override
  void close() {}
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
