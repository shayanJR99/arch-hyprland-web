#!/usr/bin/env bash
set -euo pipefail

USERNAME="${USERNAME:-archuser}"
USER_HOME="/home/${USERNAME}"
RESOLUTION="${RESOLUTION:-1920x1080}"
REFRESH_RATE="${REFRESH_RATE:-60}"
LIBGL_SW="${LIBGL_ALWAYS_SOFTWARE:-1}"
VKMS_DEV="${VKMS_CARD:-/dev/dri/card2}"

echo "[1/4] Preparing isolated vkms display (${VKMS_DEV}) and capabilities..."
mkdir -p "${USER_HOME}/.config" "${USER_HOME}/.cache/hyprland"
chown -R "${USERNAME}:${USERNAME}" "${USER_HOME}"

if [ -d /dev/dri ]; then
    chmod 666 /dev/dri/* 2>/dev/null || true
fi

if [ -x /usr/bin/Hyprland ]; then
    setcap cap_sys_admin+ep /usr/bin/Hyprland 2>/dev/null || true
setcap -r /usr/bin/btop 2>/dev/null || true
fi

cat << 'HYPRSCRIPT' > /tmp/start_hypr.sh
#!/usr/bin/env bash
set -euo pipefail

export XDG_RUNTIME_DIR="/tmp/runtime-__USERNAME__"
mkdir -p "${XDG_RUNTIME_DIR}"
chmod 700 "${XDG_RUNTIME_DIR}"

dbus-daemon --session --address="unix:path=${XDG_RUNTIME_DIR}/bus" --nofork --nopidfile --syslog-only >/dev/null 2>&1 &
export DBUS_SESSION_BUS_ADDRESS="unix:path=${XDG_RUNTIME_DIR}/bus"
export XDG_SESSION_TYPE=wayland
export XDG_CURRENT_DESKTOP=Hyprland
export XDG_SESSION_DESKTOP=Hyprland
export LIBSEAT_BACKEND=noop
export XDG_SEAT=seat0
export AQ_DRM_DEVICES="__VKMS_DEV__"
export AQ_NO_MODIFIERS=1
export WLR_NO_HARDWARE_CURSORS=1
export LIBGL_ALWAYS_SOFTWARE="__LIBGL_SW__"
export GALLIUM_DRIVER=llvmpipe

start-hyprland -- --config "/home/__USERNAME__/.config/hypr/hyprland.conf" > /tmp/hyprland.log 2>&1 &
HYPR_PID=$!

HYPR_WL=""
for i in $(seq 1 50); do
    kill -0 "${HYPR_PID}" 2>/dev/null || break
    HYPR_SIG=$(ls "${XDG_RUNTIME_DIR}/hypr" 2>/dev/null | head -n 1 || true)
    NEW_WL=$(ls "${XDG_RUNTIME_DIR}"/wayland-* 2>/dev/null | grep -v '\.lock$' | head -n 1 || true)
    if [ -n "${HYPR_SIG}" ] && [ -S "${XDG_RUNTIME_DIR}/hypr/${HYPR_SIG}/.socket.sock" ] && [ -n "${NEW_WL}" ]; then
        export HYPRLAND_INSTANCE_SIGNATURE="${HYPR_SIG}"
        HYPR_WL=$(basename "${NEW_WL}")
        export WAYLAND_DISPLAY="${HYPR_WL}"
        break
    fi
    sleep 0.2
done

if [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || [ -z "${HYPR_WL}" ]; then
    echo "ERROR: Hyprland failed to start. Logs:"
    cat /tmp/hyprland.log 2>/dev/null || true
    cat "${XDG_RUNTIME_DIR}"/hypr/*/hyprland.log 2>/dev/null | tail -n 30 || true
    exit 1
fi

hyprctl keyword monitor ",__RESOLUTION__@__REFRESH_RATE__,0x0,1" >/dev/null 2>&1 || true
sleep 0.4
if hyprctl monitors | grep -q "0x0@"; then
    hyprctl keyword monitor ",preferred,0x0,1" >/dev/null 2>&1 || true
    sleep 0.4
fi

echo "[3/4] Starting wayvnc on 127.0.0.1:5900 (display: ${WAYLAND_DISPLAY})..."
wayvnc 127.0.0.1 5900 > /tmp/wayvnc.log 2>&1 &
HYPRSCRIPT

sed -i \
    -e "s|__USERNAME__|${USERNAME}|g" \
    -e "s|__VKMS_DEV__|${VKMS_DEV}|g" \
    -e "s|__LIBGL_SW__|${LIBGL_SW}|g" \
    -e "s|__RESOLUTION__|${RESOLUTION}|g" \
    -e "s|__REFRESH_RATE__|${REFRESH_RATE}|g" \
    /tmp/start_hypr.sh
chmod 755 /tmp/start_hypr.sh

echo "[2/4] Launching Hyprland..."
su - "${USERNAME}" -c "bash /tmp/start_hypr.sh"

for i in $(seq 1 30); do
    if bash -c "echo > /dev/tcp/127.0.0.1/5900" >/dev/null 2>&1; then
        break
    fi
    sleep 0.2
done

if ! bash -c "echo > /dev/tcp/127.0.0.1/5900" >/dev/null 2>&1; then
    echo "ERROR: wayvnc failed to listen on port 5900. Logs:"
    cat /tmp/wayvnc.log 2>/dev/null || true
    exit 1
fi

echo "[4/4] Starting noVNC web proxy on port 6080..."
AUTH_ARGS=()
if [ -n "${WEB_PASSWORD:-}" ]; then
    WEB_USER="${WEB_USER:-archuser}"
    AUTH_ARGS=(--auth-plugin=BasicHTTPAuth --auth-source="${WEB_USER}:${WEB_PASSWORD}")
fi

exec websockify --web=/usr/share/webapps/novnc "${AUTH_ARGS[@]}" 0.0.0.0:6080 127.0.0.1:5900
