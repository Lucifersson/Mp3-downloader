#!/usr/bin/env bash
set -euo pipefail

# Publish this project to GitHub with minimal input.
# - If GitHub CLI (gh) is available, it can create the repo automatically.
# - Otherwise, it asks you for an existing remote URL and pushes.
#
# Usage:
#   bash scripts/publish_github.sh

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")"/.. && pwd)"
cd "$PROJECT_DIR"

has_cmd() { command -v "$1" >/dev/null 2>&1; }

if ! has_cmd git; then
  echo "[ERROR] git no está instalado o no está en el PATH. Instálalo y vuelve a intentarlo." >&2
  exit 1
fi

# Initialize repository if missing
if [ ! -d .git ]; then
  echo "[INFO] Inicializando repositorio git..."
  git init
fi

# Ensure default branch is main
# (If HEAD is unborn, this will rename on first commit.)
DEFAULT_BRANCH="main"

# Add all and make an initial commit if needed
if [ -z "$(git rev-parse --verify HEAD 2>/dev/null || true)" ]; then
  echo "[INFO] Preparando el primer commit..."
  git add .
  # Check for user identity
  if ! git config user.email >/dev/null; then
    echo "[ERROR] git user.email no está configurado. Ejecuta: git config --global user.email \"tu-email@ejemplo.com\"" >&2
    exit 1
  fi
  if ! git config user.name >/dev/null; then
    echo "[ERROR] git user.name no está configurado. Ejecuta: git config --global user.name \"Tu Nombre\"" >&2
    exit 1
  fi
  git commit -m "Initial commit: MP3 Downloader"
fi

# Ensure we are on main
current_branch=$(git rev-parse --abbrev-ref HEAD)
if [ "$current_branch" != "$DEFAULT_BRANCH" ]; then
  git branch -M "$DEFAULT_BRANCH" || true
fi

REMOTE_EXISTS=false
if git remote get-url origin >/dev/null 2>&1; then
  REMOTE_EXISTS=true
fi

if $REMOTE_EXISTS; then
  echo "[INFO] Remote 'origin' ya existe: $(git remote get-url origin)"
else
  # Try to use gh to create the repo automatically
  if has_cmd gh; then
    echo -n "¿Crear el repositorio en GitHub automáticamente con 'gh'? [s/N]: "
    read -r REPLY
    if [[ "$REPLY" =~ ^[sS]$ ]]; then
      echo -n "Nombre del repositorio (sin owner, se usará tu cuenta por defecto): "
      read -r REPO_NAME
      if [ -z "$REPO_NAME" ]; then
        echo "[ERROR] Nombre de repositorio vacío." >&2
        exit 1
      fi
      echo -n "Visibilidad (public|private) [public]: "
      read -r VIS
      VIS=${VIS:-public}
      echo "[INFO] Creando repo con gh..."
      # --remote=origin and --push set origin and push automatically
      gh repo create "$REPO_NAME" --source=. --$VIS --remote=origin --push
    else
      echo "[INFO] No se utilizará gh. Configura manualmente el remoto."
    fi
  fi

  if ! git remote get-url origin >/dev/null 2>&1; then
    echo -n "Pega la URL del repositorio remoto (por ejemplo, https://github.com/USUARIO/REPO.git): "
    read -r REMOTE_URL
    if [ -z "$REMOTE_URL" ]; then
      echo "[WARN] No se proporcionó URL remota. Puedes hacerlo más tarde con: git remote add origin <URL>" >&2
      echo "[INFO] Publicación en GitHub no completada (faltó remoto)." >&2
      exit 0
    fi
    git remote add origin "$REMOTE_URL"
  fi
fi

echo "[INFO] Subiendo a GitHub..."
# Set upstream on first push
if git ls-remote --exit-code origin "$DEFAULT_BRANCH" >/dev/null 2>&1; then
  git push origin "$DEFAULT_BRANCH"
else
  git push -u origin "$DEFAULT_BRANCH"
fi

echo "[SUCCESS] Publicado en GitHub. Repositorio remoto: $(git remote get-url origin)"