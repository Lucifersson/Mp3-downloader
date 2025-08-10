#!/usr/bin/env bash
set -euo pipefail

# One-step helper: installs dependencies (without personal data),
# ensures a .env stub exists, opens the browser, and starts the app.
# Usage: bash scripts/run.sh

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")"/.. && pwd)"
cd "$PROJECT_DIR"

# 1) Install everything that does not require user-specific data
bash scripts/install.sh

# 2) Ensure .env exists with placeholders (no secrets are filled)
if [ ! -f .env ]; then
  cat > .env <<'EOF'
# Credenciales de Spotify (rellénalas desde la web o manualmente)
SPOTIFY_CLIENT_ID=
SPOTIFY_CLIENT_SECRET=
# Puerto opcional (por defecto 5000)
# PORT=5000
EOF
  echo "[INFO] Archivo .env creado con marcadores de posición."
fi

# 3) Determine port (best-effort reading from .env), fallback 5000
PORT_VAL="5000"
if [ -f .env ]; then
  # Read last non-comment PORT=... line if present
  if command -v grep >/dev/null 2>&1; then
    maybe_port=$(grep -E "^[[:space:]]*PORT[[:space:]]*=" .env | tail -n1 | sed -E 's/^[[:space:]]*PORT[[:space:]]*=[[:space:]]*//') || true
    if [ -n "${maybe_port:-}" ]; then
      PORT_VAL="$maybe_port"
    fi
  fi
fi

APP_URL="http://localhost:${PORT_VAL}"

# 4) Schedule opening the browser shortly after starting
open_url() {
  if command -v xdg-open >/dev/null 2>&1; then
    xdg-open "$APP_URL" >/dev/null 2>&1 || true
  elif command -v open >/dev/null 2>&1; then
    open "$APP_URL" >/dev/null 2>&1 || true
  else
    echo "[INFO] Abre tu navegador en: $APP_URL"
  fi
}
(
  sleep 2
  open_url
) &

# 5) Start the app with venv's python (foreground, shows logs)
if [ -x .venv/bin/python ]; then
  echo "[INFO] Iniciando la aplicación en $APP_URL ..."
  exec .venv/bin/python app.py
else
  echo "[ERROR] No se encontró .venv/bin/python. ¿Falló la instalación?" >&2
  exit 1
fi
