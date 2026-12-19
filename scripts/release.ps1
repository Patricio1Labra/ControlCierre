# Script para crear release en GitHub con build incluido
# Ejecutar: .\scripts\release.ps1
# O pedirle al agente: "sube la version"

$ghPath = "C:\Program Files\GitHub CLI\gh.exe"
$buildDir = "build\windows\x64\runner\Release"
$repo = "Patricio1Labra/ControlCierre"

if (-not (Test-Path $ghPath)) {
    Write-Host "ERROR: GitHub CLI no esta instalado" -ForegroundColor Red
    Write-Host "Instalar con: winget install GitHub.cli"
    exit 1
}

# Verificar autenticacion
$status = & $ghPath auth status 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: No autenticado en GitHub" -ForegroundColor Red
    Write-Host "Ejecutar: gh auth login"
    exit 1
}

# Leer version del pubspec.yaml
$pubspec = Get-Content "pubspec.yaml" -Raw
if ($pubspec -match 'version:\s+(\d+\.\d+\.\d+)\+(\d+)') {
    $version = $Matches[1]
    $buildNumber = $Matches[2]
} else {
    Write-Host "ERROR: No se pudo leer la version de pubspec.yaml" -ForegroundColor Red
    exit 1
}

Write-Host "Version detectada: v$version+$buildNumber" -ForegroundColor Cyan

# Confirmar
$confirm = Read-Host "Crear release v$version? (s/n)"
if ($confirm -ne "s") {
    Write-Host "Cancelado." -ForegroundColor Yellow
    exit 0
}

# 1. Build de release
Write-Host ""
Write-Host "Buildando Flutter Windows release..." -ForegroundColor Yellow
flutter build windows --release
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR en el build" -ForegroundColor Red
    exit 1
}
Write-Host "Build completado." -ForegroundColor Green

# 2. Crear ZIP
$zipName = "control_cierre_windows_$version.zip"
$zipPath = "build\$zipName"

Write-Host "Creando ZIP: $zipName..." -ForegroundColor Yellow

# Eliminar ZIP anterior si existe
if (Test-Path $zipPath) { Remove-Item $zipPath }

# Comprimir solo los archivos del build (no el ZIP anterior)
$releasePath = Resolve-Path $buildDir
$tempZipDir = "build\temp_zip"
if (Test-Path $tempZipDir) { Remove-Item $tempZipDir -Recurse }

# Copiar archivos a directorio temporal
New-Item -ItemType Directory -Path $tempZipDir -Force | Out-Null
Copy-Item "$releasePath\*" -Destination $tempZipDir -Recurse -Exclude "*.zip"

# Crear ZIP
Compress-Archive -Path "$tempZipDir\*" -DestinationPath $zipPath -Force
Remove-Item $tempZipDir -Recurse

$zipSize = [math]::Round((Get-Item $zipPath).Length / 1MB, 1)
Write-Host "ZIP creado: $zipSize MB" -ForegroundColor Green

# 3. Verificar que el tag exista
$tagExists = git tag -l "v$version"
if (-not $tagExists) {
    Write-Host "Tag v$version no existe. Creando..." -ForegroundColor Yellow
    git tag -a "v$version" -m "v$version"
    git push origin "v$version"
    Write-Host "Tag creado y subido." -ForegroundColor Green
} else {
    $remoteTag = git ls-remote --tags origin "v$version"
    if (-not $remoteTag) {
        Write-Host "Tag local no esta en el remote. Subiendo..." -ForegroundColor Yellow
        git push origin "v$version"
    }
}

# 4. Pedir descripcion
Write-Host ""
Write-Host "Descripcion del release (presionar Enter en linea vacia para terminar):" -ForegroundColor Cyan
$lines = @()
while ($true) {
    $line = Read-Host "  "
    if ($line -eq "") { break }
    $lines += $line
}
$notes = $lines -join "`n"

if ([string]::IsNullOrWhiteSpace($notes)) {
    $notes = "Release v$version"
}

# 5. Crear release con ZIP como asset
Write-Host ""
Write-Host "Creando release v$version con ZIP..." -ForegroundColor Yellow

& $ghPath release create "v$version" $zipPath `
    --repo $repo `
    --title "v$version" `
    --notes $notes

if ($LASTEXITCODE -eq 0) {
    Write-Host ""
    Write-Host "Release creado con ZIP!" -ForegroundColor Green
    Write-Host "https://github.com/$repo/releases/tag/v$version"
} else {
    Write-Host "ERROR al crear el release" -ForegroundColor Red
    exit 1
}
