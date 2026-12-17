import 'dart:io';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'screens/cierre_diario_screen.dart';
import 'services/logger_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  Object? errorInicializacion;
  try {
    // Inicializar logger
    await logger.initialize();
    await logger.info('App', 'Aplicación iniciando...');

    // Inicializar sqflite_ffi para Windows/Linux/Mac
    if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      await logger.info('App',
          'Inicializando sqflite_ffi para ${Platform.operatingSystem}');
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    await initializeDateFormatting('es_ES', null);
    await logger.info('App', 'Aplicación iniciada correctamente');
  } catch (e, stackTrace) {
    errorInicializacion = e;
    try {
      await logger.error('App', 'Error al inicializar la aplicación',
          error: e, stackTrace: stackTrace);
    } catch (_) {}
  }

  if (errorInicializacion != null) {
    runApp(_AppErrorInicializacion(error: '$errorInicializacion'));
  } else {
    runApp(const ControlCierreApp());
  }
}

class _AppErrorInicializacion extends StatelessWidget {
  final String error;

  const _AppErrorInicializacion({required this.error});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Control de Cierre',
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, size: 48, color: Colors.red),
                const SizedBox(height: 12),
                const Text(
                  'No se pudo iniciar la aplicación',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Revisa los permisos de archivos y vuelve a intentarlo.\n$error',
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ControlCierreApp extends StatelessWidget {
  const ControlCierreApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Control de Cierre',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('es', 'ES'),
      ],
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.blue,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        cardTheme: const CardThemeData(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
        ),
      ),
      home: const CierreDiarioScreen(),
    );
  }
}
