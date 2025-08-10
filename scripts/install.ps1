#requires -version 5.1
<#!
This script installs Python 3 and FFmpeg on Windows using winget/chocolatey/scoop when available,
creates a virtual environment, and installs Python requirements.
Usage (PowerShell):
  Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
  ./scripts/install.ps1
!>

$ErrorActionPreference = 'Stop'
$projectDir = Split-Path -Parent $PSScriptRoot
Set-Location $projectDir

function Has-Command {
  param([Parameter(Mandatory=$true)][string]$Name)
  return [bool](Get-Command $Name -ErrorAction SilentlyContinue)
}

function Try-Install-With-PackageManagers {
  param(
    [string]$WingetId,
    [string]$ChocolateyPkg,
    [string]$ScoopPkg
  )
  $installed = $false
  if (Has-Command winget -and $WingetId) {
    try {
      Write-Host "[INFO] Installing $WingetId via winget..."
      winget install --id $WingetId -e --accept-source-agreements --accept-package-agreements -h 0
      $installed = $true
    } catch { Write-Warning "winget install failed: $($_.Exception.Message)" }
  }
  if (-not $installed -and (Has-Command choco) -and $ChocolateyPkg) {
    try {
      Write-Host "[INFO] Installing $ChocolateyPkg via chocolatey..."
      choco install $ChocolateyPkg -y
      $installed = $true
    } catch { Write-Warning "choco install failed: $($_.Exception.Message)" }
  }
  if (-not $installed -and (Has-Command scoop) -and $ScoopPkg) {
    try {
      Write-Host "[INFO] Installing $ScoopPkg via scoop..."
      scoop install $ScoopPkg
      $installed = $true
    } catch { Write-Warning "scoop install failed: $($_.Exception.Message)" }
  }
  return $installed
}

# 1) Ensure Python 3
$pythonExe = $null
if (Has-Command py) {
  try {
    & py -3 -V | Out-Null
    $pythonExe = (Get-Command py).Source + ' -3'
  } catch {}
}
if (-not $pythonExe -and (Has-Command python)) {
  try {
    & python --version | Out-Null
    $pythonExe = (Get-Command python).Source
  } catch {}
}

if (-not $pythonExe) {
  Write-Host "[INFO] Python 3 not found. Attempting to install..."
  $ok = Try-Install-With-PackageManagers -WingetId 'Python.Python.3' -ChocolateyPkg 'python' -ScoopPkg 'python'
  if (-not $ok) {
    Write-Warning "Could not install Python automatically. Please install Python 3 from https://www.python.org/downloads/ and re-run."
    exit 1
  }
  # Re-detect
  if (Has-Command py) {
    try { & py -3 -V | Out-Null; $pythonExe = (Get-Command py).Source + ' -3' } catch {}
  }
  if (-not $pythonExe -and (Has-Command python)) {
    try { & python --version | Out-Null; $pythonExe = (Get-Command python).Source } catch {}
  }
  if (-not $pythonExe) {
    Write-Error "Python 3 seems not available after installation."
  }
}

Write-Host ("[INFO] Using Python: {0}" -f $pythonExe)

# 2) Ensure pip and venv
try { & $pythonExe -m ensurepip --upgrade | Out-Null } catch {}

# 3) Ensure FFmpeg
if (-not (Has-Command ffmpeg)) {
  Write-Host "[INFO] FFmpeg not found. Attempting to install..."
  $ok = Try-Install-With-PackageManagers -WingetId 'FFmpeg.FFmpeg' -ChocolateyPkg 'ffmpeg' -ScoopPkg 'ffmpeg'
  if (-not $ok) {
    Write-Warning "FFmpeg could not be installed automatically. MP3 conversion will fail until FFmpeg is installed."
  }
}

# 4) Create venv if missing
$venvDir = Join-Path $projectDir '.venv'
$venvPython = Join-Path $venvDir 'Scripts\python.exe'
if (-not (Test-Path $venvPython)) {
  Write-Host "[INFO] Creating virtual environment in .venv ..."
  & $pythonExe -m venv $venvDir
}

# 5) Install requirements using venv's python (no activation required)
& $venvPython -m pip install --upgrade pip setuptools wheel
& $venvPython -m pip install -r (Join-Path $projectDir 'requirements.txt')

Write-Host "[SUCCESS] Environment ready. To start the app:" -ForegroundColor Green
Write-Host "         .\.venv\Scripts\Activate.ps1; python app.py"
