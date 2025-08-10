#requires -version 5.1
<#!
Publish this project to GitHub with minimal input.
- If GitHub CLI (gh) is available and authenticated, it can create the repo automatically.
- Otherwise, you'll be asked for a remote URL to push to.

Usage (PowerShell):
  Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
  ./scripts/publish_github.ps1
!>

$ErrorActionPreference = 'Stop'
$projectDir = Split-Path -Parent $PSScriptRoot
Set-Location $projectDir

function Has-Command {
  param([Parameter(Mandatory=$true)][string]$Name)
  return [bool](Get-Command $Name -ErrorAction SilentlyContinue)
}

if (-not (Has-Command git)) {
  Write-Error "git no está instalado o no está en el PATH. Instálalo y vuelve a intentarlo."
}

# Initialize repo if missing
if (-not (Test-Path (Join-Path $projectDir '.git'))) {
  Write-Host "[INFO] Inicializando repositorio git..."
  git init | Out-Null
}

$DEFAULT_BRANCH = 'main'

# First commit if none
$headExists = $false
try {
  git rev-parse --verify HEAD *> $null
  if ($LASTEXITCODE -eq 0) { $headExists = $true }
} catch { $headExists = $false }

if (-not $headExists) {
  Write-Host "[INFO] Preparando el primer commit..."
  git add . | Out-Null
  # Check git identity
  $userEmail = git config user.email
  if (-not $userEmail) {
    throw "git user.email no está configurado. Ejecuta: git config --global user.email 'tu-email@ejemplo.com'"
  }
  $userName = git config user.name
  if (-not $userName) {
    throw "git user.name no está configurado. Ejecuta: git config --global user.name 'Tu Nombre'"
  }
  git commit -m "Initial commit: MP3 Downloader" | Out-Null
}

# Ensure main branch
try { git branch -M $DEFAULT_BRANCH | Out-Null } catch {}

# Remote detection
$remoteUrl = $null
try { $remoteUrl = git remote get-url origin 2>$null } catch {}

if ($remoteUrl) {
  Write-Host ("[INFO] Remote 'origin' ya existe: {0}" -f $remoteUrl)
} else {
  # Offer gh auto-create if installed
  $useGh = $false
  if (Has-Command gh) {
    $ans = Read-Host "¿Crear el repositorio en GitHub automáticamente con 'gh'? (s/N)"
    if ($ans -match '^[sS]$') { $useGh = $true }
  }

  if ($useGh) {
    $repoName = Read-Host "Nombre del repositorio (sin owner; se usará tu cuenta por defecto)"
    if (-not $repoName) { throw "Nombre de repositorio vacío." }
    $vis = Read-Host "Visibilidad (public|private) [public]"
    if (-not $vis) { $vis = 'public' }
    Write-Host "[INFO] Creando repo con gh..."
    # --remote=origin and --push set origin and push automatically
    gh repo create $repoName --source=. --$vis --remote=origin --push
  } else {
    $remoteUrl = Read-Host "Pega la URL del repositorio remoto (p.ej. https://github.com/USUARIO/REPO.git)"
    if (-not $remoteUrl) {
      Write-Warning "No se proporcionó URL remota. Puedes configurarla más tarde con: git remote add origin <URL>"
      Write-Host "[INFO] Publicación en GitHub no completada (faltó remoto)."
      exit 0
    }
    git remote add origin $remoteUrl | Out-Null
  }
}

Write-Host "[INFO] Subiendo a GitHub..."
# Determine if branch exists remotely
$existsRemote = $false
try { git ls-remote --exit-code origin $DEFAULT_BRANCH *> $null; if ($LASTEXITCODE -eq 0) { $existsRemote = $true } } catch {}

if ($existsRemote) {
  git push origin $DEFAULT_BRANCH
} else {
  git push -u origin $DEFAULT_BRANCH
}

$finalRemote = ''
try { $finalRemote = git remote get-url origin 2>$null } catch {}
Write-Host ("[SUCCESS] Publicado en GitHub. Repositorio remoto: {0}" -f $finalRemote) -ForegroundColor Green
