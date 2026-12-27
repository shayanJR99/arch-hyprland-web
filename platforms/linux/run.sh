#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

find_vkms_card() {
    VKMS_CARD=""
    for c in /sys/class/drm/card*; do
        if readlink -f "$c/device" 2>/dev/null | grep -qi "vkms"; then
            VKMS_CARD="/dev/dri/$(basename "$c")"
            break
        fi
    done
}

find_vkms_card
if [ -z "${VKMS_CARD}" ]; then
    echo "==> Loading isolated vkms virtual display module..."
    sudo modprobe -r vgem 2>/dev/null || true
    sudo modprobe vkms
    sleep 0.3
    find_vkms_card
fi

if [ -z "${VKMS_CARD}" ]; then
    echo "ERROR: Could not locate isolated vkms DRM node under /dev/dri."
    exit 1
fi

export VKMS_CARD
export LIBGL_ALWAYS_SOFTWARE="${LIBGL_ALWAYS_SOFTWARE:-1}"

echo "==> Using isolated vkms virtual display node: ${VKMS_CARD}"
echo "==> Starting Arch Linux + Hyprland container..."
docker compose -f "${SCRIPT_DIR}/docker-compose.yml" up -d --build --force-recreate

echo ""
echo "=========================================================="
echo " Arch Linux + Hyprland is live!"
echo " Open in browser: http://localhost:${WEB_PORT:-6080}/vnc.html?autoconnect=true&resize=scale"
echo "=========================================================="
