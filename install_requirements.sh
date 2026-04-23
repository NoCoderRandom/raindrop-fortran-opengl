#!/usr/bin/env bash
set -euo pipefail

if ! command -v apt-get >/dev/null 2>&1; then
    echo "ERROR: install_requirements.sh currently supports apt-based Linux distributions." >&2
    echo "Install: gfortran cmake build-essential pkg-config libglfw3-dev libgl1-mesa-dev libpng-dev ffmpeg mesa-utils" >&2
    exit 1
fi

SUDO=""
if [ "$(id -u)" -ne 0 ]; then
    if ! command -v sudo >/dev/null 2>&1; then
        echo "ERROR: sudo is required when not running as root." >&2
        exit 1
    fi
    SUDO="sudo"
fi

$SUDO apt-get update
$SUDO apt-get install -y \
    build-essential \
    cmake \
    ffmpeg \
    gfortran \
    libgl1-mesa-dev \
    libglfw3-dev \
    libpng-dev \
    mesa-utils \
    pkg-config

echo "Requirements installed for raindrop."
