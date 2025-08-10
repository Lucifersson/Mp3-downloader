#requires -version 5.1
<#
One-step helper for Windows: installs dependencies (no personal data),
creates a .env stub if missing, opens the browser, and starts the app.
Usage (PowerShell):
  Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
  ./scripts/run.ps1
#>

$ErrorActionPreference = 'Stop'
$projectDir = Split-Path -Parent $PSScriptRoot
Set-Location $projectDir

# 1) Install everything that does not require user-specific data
Write-Host "[INFO] Running installer..." -ForegroundColor Cyan
./scripts/install.ps1

# 2) Ensure .env exists with placeholders (no secrets)
$envFile = Join-Path $projectDir '.env'
if (-not (Test-Path $envFile)) {
  @'
# Credenciales de Spotify (rellénalas desde la web o manualmente)
SPOTIFY_CLIENT_ID=
SPOTIFY_CLIENT_SECRET=
# Puerto opcional (por defecto 5000)
# PORT=5000
'@ | Set-Content -Path $envFile -Encoding UTF8
  Write-Host "[INFO] Archivo .env creado con marcadores de posición." -ForegroundColor Yellow
}

# 3) Determine port from .env if present
$port = 5000
if (Test-Path $envFile) {
  try {
    $line = (Select-String -Path $envFile -Pattern '^[\s]*PORT[\s]*=' -AllMatches | Select-Object -Last 1).Line
    if ($line) {
      $portStr = ($line -split '=',2)[1].Trim()
      if ($portStr) { $port = [int]$portStr }
    }
  } catch { }
}

$appUrl = "http://localhost:$port"

# 4) Open browser
try { Start-Process $appUrl } catch { Write-Host "[INFO] Abre tu navegador en: $appUrl" }

# 5) Start the app using venv's python (foreground to show logs)
$venvPython = Join-Path $projectDir '.venv\Scripts\python.exe'
if (-not (Test-Path $venvPython)) {
  Write-Error "No se encontró $venvPython. ¿Falló la instalación?"
}
Write-Host "[INFO] Iniciando la aplicación en $appUrl ..." -ForegroundColor Green
& $venvPython app.py