#!/usr/bin/env bash
set -euo pipefail

USERNAME="${USERNAME:-archuser}"
USER_HOME="/home/${USERNAME}"
RESOLUTION="${RESOLUTION:-1920x1080}"
REFRESH_RATE="${REFRESH_RATE:-60}"

echo "[1/5] Configuring permissions and /dev/dri access..."
mkdir -p "${USER_HOME}/.config"
chown -R "${USERNAME}:${USERNAME}" "${USER_HOME}"

if [ -d /dev/dri ]; then
    for dev in /dev/dri/card* /dev/dri/renderD*; do
        if [ -e "$dev" ]; then
            DEV_GID=$(stat -c '%g' "$dev")
            GRP_NAME="dri_host_${DEV_GID}"
            getent group "${DEV_GID}" >/dev/null 2>&1 || groupadd -g "${DEV_GID}" "${GRP_NAME}"
            EXISTING_GRP=$(getent group "${DEV_GID}" | cut -d: -f1)
            usermod -aG "${EXISTING_GRP}" "${USERNAME}"
        fi
    done
else
    echo "WARNING: /dev/dri not found! Hyprland requires a DRM device (hardware GPU or vkms kernel module)."
fi

echo "[2/5] Starting seatd daemon..."
rm -f /run/seatd.sock
seatd -g seat -u "${USERNAME}" &
SEATD_PID=$!

for i in $(seq 1 30); do
    [ -S /run/seatd.sock ] && break
    sleep 0.2
done

if [ ! -S /run/seatd.sock ]; then
    echo "ERROR: seatd socket failed to initialize."
    exit 1
fi

# ایجاد یک کانفیگ پایه در صورتی که پوشه dotfiles هنوز مانت نشده باشد
if [ ! -f "${USER_HOME}/.config/hypr/hyprland.conf" ]; then
    mkdir -p "${USER_HOME}/.config/hypr"
    cat <<EOF > "${USER_HOME}/.config/hypr/hyprland.conf"
monitor=HEADLESS-1,${RESOLUTION}@${REFRESH_RATE},0x0,1
exec-once = waybar
exec-once = kitty
bind = SUPER, Return, exec, kitty
bind = SUPER, Q, killactive,
EOF
    chown -R "${USERNAME}:${USERNAME}" "${USER_HOME}/.config"
fi

echo "[3/5] Launching Hyprland session as ${USERNAME}..."
su - "${USERNAME}" -c "
    export XDG_RUNTIME_DIR=/tmp/runtime-${USERNAME}
    mkdir -p \${XDG_RUNTIME_DIR}
    chmod 700 \${XDG_RUNTIME_DIR}
    export XDG_SESSION_TYPE=wayland
    export XDG_CURRENT_DESKTOP=Hyprland
    export XDG_SESSION_DESKTOP=Hyprland
    export WLR_NO_HARDWARE_CURSORS=1
    export AQ_NO_MODIFIERS=1
    export LIBGL_ALWAYS_SOFTWARE=\${LIBGL_ALWAYS_SOFTWARE:-0}

    Hyprland > /tmp/hyprland.log 2>&1 &

    # انتظار برای ساخته شدن سوکت IPC هایپرلند
    for i in \$(seq 1 50); do
        HYPR_SIG=\$(ls \${XDG_RUNTIME_DIR}/hypr 2>/dev/null | head -n 1 || true)
        if [ -n \"\${HYPR_SIG}\" ] && [ -S \"\${XDG_RUNTIME_DIR}/hypr/\${HYPR_SIG}/.socket.sock\" ]; then
            export HYPRLAND_INSTANCE_SIGNATURE=\${HYPR_SIG}
            break
        fi
        sleep 0.2
    done

    if [ -z \"\${HYPRLAND_INSTANCE_SIGNATURE:-}\" ]; then
        echo 'ERROR: Hyprland failed to start. Check /tmp/hyprland.log:'
        cat /tmp/hyprland.log
        exit 1
    fi

    # ساخت مانیتور مجازی و اعمال رزولوشن
    hyprctl output create headless HEADLESS-1 >/dev/null 2>&1 || true
    hyprctl keyword monitor \"HEADLESS-1,${RESOLUTION}@${REFRESH_RATE},0x0,1\" >/dev/null 2>&1 || true

    echo '[4/5] Starting wayvnc on 127.0.0.1:5900...'
    wayvnc 127.0.0.1 5900 > /tmp/wayvnc.log 2>&1 &
"

# انتظار برای آماده شدن پورت VNC
for i in $(seq 1 30); do
    if bash -c "echo > /dev/tcp/127.0.0.1/5900" >/dev/null 2>&1; then
        break
    fi
    sleep 0.2
done

echo "[5/5] Starting noVNC web proxy on port 6080..."
trap 'kill ${SEATD_PID} 2>/dev/null || true; exit 0' SIGTERM SIGINT
exec websockify --web=/usr/share/webapps/novnc 0.0.0.0:6080 127.0.0.1:5900