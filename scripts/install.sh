#!/usr/bin/env bash
set -euo pipefail

# This script installs Python 3, FFmpeg, creates a virtual environment, and installs pip requirements.
# It supports common package managers (apt, dnf, pacman, apk, brew) on Linux/macOS.
# Usage: bash scripts/install.sh

PROJECT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")"/.. && pwd)"
cd "$PROJECT_DIR"

has_cmd() { command -v "$1" >/dev/null 2>&1; }

install_with_pkg_manager() {
  local pkg="$1"
  if has_cmd apt-get; then
    echo "[INFO] Installing $pkg via apt-get..."
    sudo apt-get update && sudo apt-get install -y "$pkg"
  elif has_cmd dnf; then
    echo "[INFO] Installing $pkg via dnf..."
    sudo dnf install -y "$pkg"
  elif has_cmd pacman; then
    echo "[INFO] Installing $pkg via pacman..."
    sudo pacman -Sy --noconfirm "$pkg"
  elif has_cmd apk; then
    echo "[INFO] Installing $pkg via apk..."
    sudo apk add --no-cache "$pkg"
  elif has_cmd brew; then
    echo "[INFO] Installing $pkg via Homebrew..."
    brew install "$pkg"
  else
    echo "[WARN] No supported package manager found to install $pkg automatically. Please install it manually."
    return 1
  fi
}

# 1) Ensure Python 3 is installed
PYTHON_BIN=""
if has_cmd python3; then
  PYTHON_BIN="python3"
elif has_cmd python; then
  # macOS may map 'python' to Python3 via pyenv/brew
  PYTHON_BIN="python"
else
  echo "[INFO] Python 3 not found. Attempting to install..."
  # Try installing python3 first
  install_with_pkg_manager python3 || true
  if has_cmd python3 || has_cmd python; then
    :
  else
    # Some platforms (brew, pacman) use 'python' package name
    echo "[INFO] Trying to install 'python' package as fallback..."
    install_with_pkg_manager python || true
  fi
  if has_cmd python3; then
    PYTHON_BIN="python3"
  elif has_cmd python; then
    PYTHON_BIN="python"
  else
    echo "[ERROR] Python 3 could not be installed automatically. Please install Python 3 and re-run."
    exit 1
  fi
fi

echo "[INFO] Using Python at: $($PYTHON_BIN -c 'import sys,shutil; print(sys.executable)')"

# 2) Ensure pip is available
if ! "$PYTHON_BIN" -m pip --version >/dev/null 2>&1; then
  echo "[INFO] pip not found. Installing ensurepip..."
  "$PYTHON_BIN" -m ensurepip --upgrade || true
fi

# 3) Ensure FFmpeg is installed (yt-dlp postprocessing requires it)
if ! has_cmd ffmpeg; then
  echo "[INFO] FFmpeg not found. Attempting to install..."
  install_with_pkg_manager ffmpeg || true
  if ! has_cmd ffmpeg; then
    echo "[WARN] FFmpeg could not be installed automatically. You can continue, but MP3 conversion will fail until FFmpeg is installed."
  fi
fi

# 4) Create virtual environment
VENV_DIR=".venv"
if [ ! -d "$VENV_DIR" ]; then
  echo "[INFO] Creating virtual environment in $VENV_DIR ..."
  "$PYTHON_BIN" -m venv "$VENV_DIR"
fi

# 5) Activate venv and install requirements
# shellcheck disable=SC1091
source "$VENV_DIR/bin/activate" || {
  echo "[ERROR] Failed to activate virtual environment."
  exit 1
}

python -m pip install --upgrade pip setuptools wheel
python -m pip install -r requirements.txt

echo "[SUCCESS] Environment ready. To start the app:"
echo "         source .venv/bin/activate && python app.py"
