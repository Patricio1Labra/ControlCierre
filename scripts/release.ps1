# Crea un release en GitHub con el build de Windows incluido.
# Ejecutar desde cualquier carpeta: .\scripts\release.ps1
#
# Si la version de pubspec.yaml ya tiene tag, sube automaticamente la version
# (patch + build number) y actualiza pubspec.yaml antes de buildear.

$repo = "Patricio1Labra/ControlCierre"
$repoRoot = Split-Path -Parent $PSScriptRoot
$pubspecPath = Join-Path $repoRoot "pubspec.yaml"
$buildDir = Join-Path $repoRoot "build\windows\x64\runner\Release"

function Fail([string]$message) {
    Write-Host "ERROR: $message" -ForegroundColor Red
    exit 1
}

# Localizar GitHub CLI (PATH o ubicacion estandar de winget)
$ghPath = $null
$ghCmd = Get-Command gh -ErrorAction SilentlyContinue
if ($ghCmd -and $ghCmd.Source) {
    $ghPath = $ghCmd.Source
} elseif (Test-Path "C:\Program Files\GitHub CLI\gh.exe") {
    $ghPath = "C:\Program Files\GitHub CLI\gh.exe"
}
if (-not $ghPath) {
    Write-Host "ERROR: GitHub CLI no esta instalado" -ForegroundColor Red
    Write-Host "Instalar con: winget install GitHub.cli"
    exit 1
}

# Verificar herramientas y archivos
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Fail "Git no esta instalado o no esta en el PATH"
}
if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
    Fail "Flutter no esta instalado o no esta en el PATH"
}
if (-not (Test-Path $pubspecPath)) {
    Fail "No se encontro pubspec.yaml en $repoRoot"
}

# Verificar autenticacion en GitHub
& $ghPath auth status *> $null
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: No autenticado en GitHub" -ForegroundColor Red
    Write-Host "Ejecutar: gh auth login"
    exit 1
}

# Leer version de pubspec.yaml (formato x.y.z+n)
$pubspec = [System.IO.File]::ReadAllText($pubspecPath)
$m = [regex]::Match($pubspec, '(?m)^version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)')
if (-not $m.Success) {
    Fail "No se pudo leer la version de pubspec.yaml (formato esperado: x.y.z+n)"
}

$major = [int]$m.Groups[1].Value
$minor = [int]$m.Groups[2].Value
$patch = [int]$m.Groups[3].Value
$buildNumber = [int]$m.Groups[4].Value
$detected = "$major.$minor.$patch+$buildNumber"

# Tags existentes en local y remoto
$localTags = @(& git -C $repoRoot tag -l)
$remoteTags = @()
$lsOut = & git -C $repoRoot ls-remote --tags origin 2>$null
if ($LASTEXITCODE -ne 0) {
    Fail "No se pudieron consultar los tags remotos"
}
foreach ($line in $lsOut) {
    if ($line -match 'refs/tags/(.+)$') {
        $remoteTags += ($Matches[1] -replace '\^\{\}$', '')
    }
}

# Buscar la proxima version libre: si la detectada ya tiene tag, subir patch
$version = "$major.$minor.$patch"
$bumped = $false
while (($localTags -contains "v$version") -or ($remoteTags -contains "v$version")) {
    $patch++
    $buildNumber++
    $version = "$major.$minor.$patch"
    $bumped = $true
}

Write-Host "Version detectada en pubspec.yaml: $detected" -ForegroundColor Cyan
if ($bumped) {
    Write-Host "La version ya tiene tag; se usara v$version+$buildNumber" -ForegroundColor Yellow
} else {
    Write-Host "Version a publicar: v$version+$buildNumber" -ForegroundColor Cyan
}

# Confirmar
$confirm = Read-Host "Crear release v$version? (s/n)"
if ($confirm -notmatch '^[sS]') {
    Write-Host "Cancelado." -ForegroundColor Yellow
    exit 0
}

# Si la version cambio, actualizar pubspec.yaml y commitear solo ese archivo
if ($bumped) {
    $newLine = "version: $version+$buildNumber"
    $updated = $pubspec.Substring(0, $m.Index) + $newLine + $pubspec.Substring($m.Index + $m.Length)
    [System.IO.File]::WriteAllText($pubspecPath, $updated, (New-Object System.Text.UTF8Encoding($false)))
    Write-Host "pubspec.yaml actualizado: $detected -> $version+$buildNumber" -ForegroundColor Green

    & git -C $repoRoot commit -m "Bump version a v$version+$buildNumber" -- pubspec.yaml
    if ($LASTEXITCODE -ne 0) {
        Fail "No se pudo commitear el cambio de version en pubspec.yaml"
    }

    $dirty = & git -C $repoRoot status --porcelain
    if ($dirty) {
        Write-Host "ADVERTENCIA: hay cambios sin commitear; el tag solo incluira lo commiteado." -ForegroundColor Yellow
    }
}

# Verificar C++ ATL (lo requiere flutter_secure_storage_windows; si falta: LNK1104 atls.lib)
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
if (Test-Path $vswhere) {
    $hasAtl = & $vswhere -products * -latest -requires Microsoft.VisualStudio.Component.VC.ATL -property installationPath
    if (-not $hasAtl) {
        $vsPath = & $vswhere -products * -latest -property installationPath
        $installer = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vs_installer.exe"
        Fail "Falta el componente 'C++ ATL for latest v143 build tools'. Instalar con: `"$installer`" modify --installPath `"$vsPath`" --add Microsoft.VisualStudio.Component.VC.ATL --quiet --norestart"
    }
}

# Cerrar instancias abiertas para que el linker pueda sobrescribir el .exe (LNK1104)
Get-Process control_cierre -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 500

# 1. Build de release
Write-Host ""
Write-Host "Buildando Flutter Windows release..." -ForegroundColor Yellow
Push-Location $repoRoot
try {
    & flutter build windows --release
    $buildExit = $LASTEXITCODE
} finally {
    Pop-Location
}
if ($buildExit -ne 0) {
    Fail "Fallo el build de Flutter"
}
if (-not (Test-Path $buildDir)) {
    Fail "No se encontro la carpeta del build: $buildDir"
}
Write-Host "Build completado." -ForegroundColor Green

# 1.5 Copiar el runtime VC++ junto al .exe (deployment app-local) para que el
# ZIP funcione en equipos sin Visual Studio / VC++ Redistributable instalado.
$crtPaths = @(
    "${env:ProgramFiles(x86)}\Microsoft Visual Studio\*\*\VC\Redist\MSVC\*\x64\Microsoft.VC*.CRT",
    "$env:ProgramFiles\Microsoft Visual Studio\*\*\VC\Redist\MSVC\*\x64\Microsoft.VC*.CRT"
)
$crtDir = Get-ChildItem -Path $crtPaths -Directory -ErrorAction SilentlyContinue |
    Sort-Object FullName -Descending | Select-Object -First 1
if ($crtDir) {
    Copy-Item -Path (Join-Path $crtDir.FullName "*.dll") -Destination $buildDir -Force
    Write-Host "Runtime VC++ incluido desde: $($crtDir.FullName)" -ForegroundColor Green
} else {
    Write-Host "ADVERTENCIA: no se encontro el runtime VC++ (VC\Redist\MSVC). Los equipos destino necesitaran el Visual C++ Redistributable x64." -ForegroundColor Yellow
}

# 2. Crear ZIP con el contenido del build (sin el propio ZIP)
$zipName = "control_cierre_windows_$version.zip"
$zipPath = Join-Path $repoRoot "build\$zipName"
if (Test-Path $zipPath) { Remove-Item $zipPath -Force }

# Eliminar ZIPs viejos dentro del build para no empaquetarlos de nuevo
Get-ChildItem -Path $buildDir -Filter "*.zip" -File -Recurse -ErrorAction SilentlyContinue |
    Remove-Item -Force -ErrorAction SilentlyContinue

Write-Host "Creando ZIP: $zipName..." -ForegroundColor Yellow
Compress-Archive -Path (Join-Path $buildDir "*") -DestinationPath $zipPath -CompressionLevel Optimal -Force
if (-not (Test-Path $zipPath)) {
    Fail "No se pudo crear el ZIP"
}
$zipSize = [math]::Round((Get-Item $zipPath).Length / 1MB, 1)
Write-Host "ZIP creado: $zipSize MB" -ForegroundColor Green

# 3. Crear y subir tag
Write-Host "Creando tag v$version..." -ForegroundColor Yellow
& git -C $repoRoot tag -a "v$version" -m "v$version"
if ($LASTEXITCODE -ne 0) {
    Fail "No se pudo crear el tag v$version"
}
& git -C $repoRoot push origin "v$version"
if ($LASTEXITCODE -ne 0) {
    & git -C $repoRoot tag -d "v$version" | Out-Null
    Fail "No se pudo subir el tag v$version"
}
Write-Host "Tag subido." -ForegroundColor Green

# 4. Pedir descripcion
Write-Host ""
Write-Host "Descripcion del release (Enter en linea vacia para terminar):" -ForegroundColor Cyan
$lines = @()
while ($true) {
    $line = Read-Host "  "
    if ([string]::IsNullOrEmpty($line)) { break }
    $lines += $line
}
$notes = ($lines -join "`n").Trim()
if ([string]::IsNullOrWhiteSpace($notes)) {
    $notes = "Release v$version"
}

# 5. Crear release con ZIP como asset (notas desde archivo para evitar problemas con saltos de linea)
$notesFile = [System.IO.Path]::GetTempFileName()
[System.IO.File]::WriteAllText($notesFile, $notes, (New-Object System.Text.UTF8Encoding($false)))

Write-Host ""
Write-Host "Creando release v$version con ZIP..." -ForegroundColor Yellow
& $ghPath release create "v$version" $zipPath `
    --repo $repo `
    --title "v$version" `
    --notes-file $notesFile
$releaseExit = $LASTEXITCODE
Remove-Item $notesFile -Force -ErrorAction SilentlyContinue

if ($releaseExit -eq 0) {
    Write-Host ""
    Write-Host "Release creado con ZIP!" -ForegroundColor Green
    Write-Host "https://github.com/$repo/releases/tag/v$version"
} else {
    Fail "No se pudo crear el release (el tag v$version quedo creado y subido)"
}
