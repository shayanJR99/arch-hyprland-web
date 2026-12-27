#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_DIR="$(cd "${SCRIPT_DIR}/../.." && pwd)"
VM_NAME="arch-hyprland"

if ! command -v limactl >/dev/null 2>&1; then
    echo "ERROR: Lima is not installed."
    echo "Install it via Homebrew: brew install lima"
    exit 1
fi

echo "==> Starting lightweight Linux VM (${VM_NAME}) via Lima..."
if ! limactl list -q | grep -qx "${VM_NAME}"; then
    sed "s|__REPO_DIR__|${REPO_DIR}\vert{}g" "${SCRIPT_DIR}/lima-arch.yaml" | limactl start --tty=false --name="${VM_NAME}" -
else
    limactl start "${VM_NAME}"
fi

echo "==> Building and launching Arch Linux + Hyprland inside VM..."
limactl shell "${VM_NAME}" bash -c "
    cd /workspace/arch-hyprland-web/platforms/linux && \
    LIBGL_ALWAYS_SOFTWARE=1 docker compose up -d --build
"

echo ""
echo "=========================================================="
echo " Arch Linux + Hyprland is live on macOS!"
echo " Open in browser: http://localhost:6080"
echo "=========================================================="
