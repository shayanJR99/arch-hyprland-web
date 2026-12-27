#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}"

echo "==> Checking DRM / GPU devices on Linux host..."
if [ ! -d /dev/dri ] || [ -z "$(ls -A /dev/dri 2>/dev/null)" ]; then
    echo "No physical /dev/dri device found. Attempting to load virtual DRM kernel module (vkms)..."
    sudo modprobe vkms || {
        echo "ERROR: Could not load 'vkms'. Install linux-modules-extra for your kernel and retry."
        exit 1
    }
fi

if ls /dev/dri/renderD* >/dev/null 2>&1; then
    echo "Hardware render node detected. Enabling hardware acceleration..."
    export LIBGL_ALWAYS_SOFTWARE=0
else
    echo "Virtual DRM device detected. Enabling Mesa software rasterizer..."
    export LIBGL_ALWAYS_SOFTWARE=1
fi

echo "==> Building and starting Arch Linux + Hyprland container..."
docker compose up -d --build

echo ""
echo "=========================================================="
echo " Arch Linux + Hyprland is live!"
echo " Open in browser: http://localhost:${WEB_PORT:-6080}"
echo "=========================================================="
