#!/usr/bin/env bash
set -euo pipefail

export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/tmp/runtime-$(id -un)}"
[ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && export HYPRLAND_INSTANCE_SIGNATURE=$(ls "${XDG_RUNTIME_DIR}/hypr" 2>/dev/null | head -n 1 || true)
if [ -z "${WAYLAND_DISPLAY:-}" ]; then
    WL_SOCK=$(ls "${XDG_RUNTIME_DIR}"/wayland-* 2>/dev/null | grep -v '\.lock$' | head -n 1 || true)
    [ -n "${WL_SOCK}" ] && export WAYLAND_DISPLAY=$(basename "${WL_SOCK}")
fi
export DBUS_SESSION_BUS_ADDRESS="unix:path=${XDG_RUNTIME_DIR}/bus"

case "${1:-}" in
    clip)
        cliphist list | rofi -dmenu -i -p "  Clipboard" | cliphist decode | wl-copy
        ;;
    keys)
        printf "%s\n" \
            "Alt + Enter        →  Open Kitty Terminal" \
            "Alt + Space        →  Application Launcher (Rofi)" \
            "Alt + Tab          →  Switch Open Windows" \
            "Alt + C            →  Clipboard History" \
            "Alt + T            →  Live Theme Switcher" \
            "Alt + B            →  Firefox Web Browser" \
            "Alt + E            →  Thunar File Manager" \
            "Alt + F            →  Maximize / Restore Window" \
            "Alt + G            →  Toggle Floating Window" \
            "Alt + Q            →  Close Active Window" \
            "Alt + 1..5         →  Switch Workspace 1-5" \
            "Alt + Shift + 1..5 →  Move Window to Workspace" \
            "Alt + Left/Right   →  Move Focus Between Windows" \
            "Alt + Mouse Drag   →  Move / Resize Floating Window" \
            | rofi -dmenu -i -p "  Shortcuts" >/dev/null || true
        ;;
    power)
        CHOICE=$(printf "  Switch Desktop Theme\n  Reload Hyprland & Bars\n  Clear Clipboard History\n  Toggle Notifications" | rofi -dmenu -i -p "⏻  Session")
        case "${CHOICE}" in
            *"Switch Desktop Theme"*)
                bash "${HOME}/.config/hypr/switch-theme.sh" --menu
                ;;
            *"Reload Hyprland"*)
                hyprctl reload >/dev/null 2>&1 || true
                pkill -x waybar 2>/dev/null || true
                sleep 0.1
                waybar -c "${HOME}/.config/waybar/config.jsonc" -s "${HOME}/.config/waybar/style.css" >/dev/null 2>&1 &
                waybar -c "${HOME}/.config/waybar/dock.jsonc" -s "${HOME}/.config/waybar/style.css" >/dev/null 2>&1 &
                ;;
            *"Clear Clipboard"*)
                cliphist wipe
                notify-send -a "Clipboard" "Clipboard Cleared" "History wiped" 2>/dev/null || true
                ;;
            *"Toggle Notifications"*)
                swaync-client -t -sw
                ;;
        esac
        ;;
esac
