# ControlCierre

Aplicación de escritorio (Flutter / Windows) para el control y cierre diario de caja de un comercio: registra facturas, boletas, pagos, movimientos, tarjetas y correcciones por sesión, genera documentos PDF/térmicos y respalda el cierre en disco y Google Drive.

## Funcionalidades

- **Cierre diario por sesiones**: apertura, tarjetas, efectivo, nombre de cajero y cierre con sesiones múltiples por día.
- **Registro de documentos**: facturas (contado, crédito y mixtas), boletas a crédito, pagos, transferencias, cheques, depósitos, notas de crédito, otros ingresos/egresos y documentos Don José.
- **Edición con auditoría**: modificación de montos y documentos desde el historial, guardando correcciones registradas.
- **Exportación PDF**: resumen diario paginado y tickets térmicos 80 mm (`pdf`, `printing`).
- **Google Drive**: subida automática del PDF de cierre mediante OAuth2.
- **Impresión**: impresión con diálogo o directa a impresora configurada (térmica o estándar).
- **Actualizaciones**: verificación y descarga de nuevas versiones desde GitHub Releases.
- **Logs**: registro local de operaciones en Documentos.

## Requisitos

- Flutter 3.x (canal stable) y Dart 3.x.
- Windows 10/11 para ejecución/empaquetado desktop (también corre en Linux/macOS con `sqflite_common_ffi`).
- Impresora térmica de 80 mm opcional.

## Ejecución

```bash
flutter pub get
flutter run -d windows
```

En Linux/macOS:

```bash
flutter run -d linux   # o -d macos
```

## Build Windows

```bash
flutter build windows --release
```

El ejecutable queda en `build/windows/x64/runner/Release/`.

Para publicar el ZIP de release: `.\scripts\release.ps1` (crea tag, release y ZIP). El script copia el runtime VC++ (`vcruntime140*.dll`, `msvcp140*.dll`) junto al ejecutable, así el ZIP corre en equipos sin Visual Studio ni VC++ Redistributable.

Requisitos de la PC de build:
- Visual Studio 2022 con el workload **Desarrollo para escritorio con C++** (incluye MSVC, Windows SDK, CMake).
- Componente **C++ ATL for latest v143 build tools** (lo requiere `flutter_secure_storage_windows`, que incluye `<atlstr.h>`; sin ATL falla la compilación).

Requisitos de los equipos de uso:
- Windows 10/11 x64.
- Nada más si usan el ZIP generado por `scripts/release.ps1`. Si se copia solo la carpeta de `flutter build windows --release`, hay que instalar el **Microsoft Visual C++ 2015-2022 Redistributable (x64)** (`winget install Microsoft.VCRedist.2015+.x64`) o faltarán `vcruntime140.dll`/`msvcp140.dll`.

## Pruebas y análisis

```bash
flutter analyze
flutter test
```

## Configuración

La configuración se guarda localmente:

- **Preferencias** (`shared_preferences`): nombre de caja, cajero, rutas de guardado, impresora, visibilidad de paneles.
- **Base de datos SQLite** (`control_cierre.db` en Documentos): cierres, documentos, correcciones, configuración de impresión y credenciales OAuth2 de Google Drive.
- **Logs**: carpeta `logs/` en Documentos.

### Google Drive

1. Crear un proyecto en Google Cloud Console y habilitar Google Drive API.
2. Crear credenciales OAuth 2.0 (tipo "App de escritorio").
3. En la app, ir a **Configuración → Configurar Google Drive**, ingresar Client ID y Client Secret, e iniciar sesión con la cuenta de Google.
4. Opcionalmente, configurar la carpeta destino y la subida automática al cerrar sesión.

### Actualización automática

La app consulta `https://api.github.com/repos/Patricio1Labra/ControlCierre/releases/latest` y descarga el asset `.zip` de Windows del release. La versión actual sale de `pubspec.yaml` (vía `package_info_plus`), y el build de Windows también toma de ahí la versión del `.exe`; `scripts/release.ps1` sube esa versión automáticamente si el tag ya existe.

## Estructura del proyecto

```
lib/
  main.dart                  Punto de entrada e inicialización
  models/                    Modelos de datos (cierre, factura, boleta, pago, etc.)
  screens/                   Pantallas (cierre diario, edición, historial, configuración)
  services/                  Servicios de DB, PDF, impresión térmica, Drive, updater, logs
  utils/                     Formateadores de entrada (CLP)
  widgets/                   Diálogo de actualización
assets/fonts/DejaVuSans.ttf  Fuente Unicode usada en PDFs
test/                        Pruebas básicas y de generación de PDF/tickets
windows/                     Runner nativo Windows
PENDIENTES.md                Backlog de mejoras no críticas pendientes
```

## Notas

- Los datos de cierre y los logs se guardan en la carpeta de Documentos del usuario, no dentro del repositorio.
