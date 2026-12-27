#!/usr/bin/env bash
set -euo pipefail

export XDG_RUNTIME_DIR="${XDG_RUNTIME_DIR:-/tmp/runtime-$(id -un)}"
[ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && export HYPRLAND_INSTANCE_SIGNATURE=$(ls "${XDG_RUNTIME_DIR}/hypr" 2>/dev/null | head -n 1 || true)
if [ -z "${WAYLAND_DISPLAY:-}" ]; then
    WL_SOCK=$(ls "${XDG_RUNTIME_DIR}"/wayland-* 2>/dev/null | grep -v '\.lock$' | head -n 1 || true)
    [ -n "${WL_SOCK}" ] && export WAYLAND_DISPLAY=$(basename "${WL_SOCK}")
fi
export DBUS_SESSION_BUS_ADDRESS="unix:path=${XDG_RUNTIME_DIR}/bus"

CONFIG_DIR="${HOME}/.config"
STATE_FILE="${CONFIG_DIR}/hypr/.current_theme"
ORDER=(catppuccin rosepine tokyonight cyberpunk nord gruvbox)
THEME_KEY="${1:-init}"

if [ "${THEME_KEY}" = "init" ]; then
    THEME_KEY=$(cat "${STATE_FILE}" 2>/dev/null || echo "catppuccin")
elif [ "${THEME_KEY}" = "--next" ]; then
    CUR=$(cat "${STATE_FILE}" 2>/dev/null || echo "catppuccin")
    THEME_KEY="catppuccin"
    for i in "${!ORDER[@]}"; do
        if [ "${ORDER[$i]}" = "${CUR}" ]; then
            NEXT_IDX=$(( (i + 1) % ${#ORDER[@]} ))
            THEME_KEY="${ORDER[$NEXT_IDX]}"
            break
        fi
    done
elif [ "${THEME_KEY}" = "--menu" ]; then
    CHOICE=$(printf "1. Catppuccin Mocha  (Velvet Pastel)\n2. Rosé Pine Moon    (Aesthetic Editorial)\n3. Tokyo Night Storm (Developer Pro)\n4. Cyberpunk 2077    (Neon Grid)\n5. Nordic Aurora     (Arctic Minimal)\n6. Gruvbox Retro     (Warm Classic)" | rofi -dmenu -i -p "  Select Rice Template")
    case "${CHOICE}" in
        *"Catppuccin"*) THEME_KEY="catppuccin" ;;
        *"Rosé Pine"*)  THEME_KEY="rosepine" ;;
        *"Tokyo Night"*)THEME_KEY="tokyonight" ;;
        *"Cyberpunk"*)  THEME_KEY="cyberpunk" ;;
        *"Nordic"*)     THEME_KEY="nord" ;;
        *"Gruvbox"*)    THEME_KEY="gruvbox" ;;
        *) exit 0 ;;
    esac
fi

PALETTE_FILE="${CONFIG_DIR}/themes/${THEME_KEY}/palette.env"
[ -f "${PALETTE_FILE}" ] || PALETTE_FILE="${CONFIG_DIR}/themes/catppuccin/palette.env"
source "${PALETTE_FILE}"
echo "${THEME_KEY}" > "${STATE_FILE}"

cat << LUAEOF > "${CONFIG_DIR}/hypr/theme.lua"
return {
    name = "${THEME_TITLE}",
    active_border = { ${HYPR_BORDERS} },
    inactive_border = "${HYPR_INACTIVE}",
    rounding = ${BORDER_RADIUS},
    gaps_in = ${GAPS_IN},
    gaps_out = ${GAPS_OUT},
    wallpaper = "${CONFIG_DIR}/wallpapers/${WALLPAPER}",
}
LUAEOF

cat << CSSEOF > "${CONFIG_DIR}/waybar/style.css"
* {
  font-family: "JetBrainsMono Nerd Font", sans-serif;
  font-size: 13px;
  font-weight: 700;
  border: none;
}
window#waybar {
  background: transparent;
  color: ${FG_TEXT};
}
#custom-launcher, #workspaces, #taskbar, #clock, #custom-theme,
#custom-clip, #custom-keys, #cpu, #memory, #custom-power,
#custom-float, #custom-max, #custom-close {
  background: ${BG_MANTLE};
  border: 1.5px solid ${SURFACE};
  border-radius: 12px;
  padding: 0 12px;
}
#custom-launcher {
  background: linear-gradient(135deg, ${ACCENT}, ${ACCENT2});
  color: ${BG_CRUST};
  font-size: 16px;
  padding: 0 16px;
  border: none;
}
#workspaces, #taskbar { padding: 4px 6px; }
#workspaces button {
  color: ${FG_SUB};
  padding: 0 9px;
  margin: 0 2px;
  border-radius: 9px;
}
#workspaces button.active {
  background: ${ACCENT};
  color: ${BG_CRUST};
  padding: 0 14px;
}
#taskbar button {
  color: ${FG_SUB};
  padding: 0 9px;
  margin: 0 2px;
  border-radius: 9px;
}
#taskbar button.active {
  background: ${SURFACE};
  color: ${ACCENT};
  border: 1px solid ${ACCENT};
}
#clock {
  color: ${FG_TEXT};
  border-color: ${ACCENT};
  padding: 0 18px;
}
#custom-theme {
  background: ${SURFACE};
  color: ${ACCENT};
  border-color: ${ACCENT};
}
#custom-float { color: ${ACCENT3}; font-size: 14px; }
#custom-max   { color: ${OK}; font-size: 14px; }
#custom-close { color: ${ERR}; font-size: 14px; }
#custom-clip  { color: ${WARN}; font-size: 14px; }
#custom-keys  { color: ${ACCENT3}; font-size: 15px; }
#cpu          { color: ${ACCENT2}; }
#memory       { color: ${ACCENT}; }
#custom-power { color: ${ERR}; font-size: 15px; }
CSSEOF

cat << DOCKEOF > "${CONFIG_DIR}/waybar/dock.css"
* {
  font-family: "JetBrainsMono Nerd Font", sans-serif;
  font-weight: 700;
  border: none;
}
window#waybar {
  background: transparent;
}
.modules-center {
  background: ${BG_MANTLE};
  border: 1.5px solid ${ACCENT};
  border-radius: 16px;
  padding: 4px 12px;
}
#custom-dock-apps, #custom-dock-term, #custom-dock-browser,
#custom-dock-files, #custom-dock-editor, #custom-dock-btop,
#custom-dock-next, #custom-dock-theme {
  font-size: 19px;
  padding: 4px 14px;
  margin: 0 3px;
  border-radius: 11px;
  background: ${BG_BASE};
}
#custom-dock-apps    { color: ${ACCENT2}; }
#custom-dock-term    { color: ${OK}; }
#custom-dock-browser { color: ${WARN}; }
#custom-dock-files   { color: ${ACCENT}; }
#custom-dock-editor  { color: ${FG_TEXT}; }
#custom-dock-btop    { color: ${ACCENT3}; }
#custom-dock-next    { color: ${ACCENT2}; }
#custom-dock-theme   { color: ${ERR}; }
DOCKEOF

cat << SWAYEOF > "${CONFIG_DIR}/swaync/style.css"
* {
  font-family: "JetBrainsMono Nerd Font", sans-serif;
  font-weight: bold;
}
.control-center {
  background: ${BG_MANTLE};
  border: 2px solid ${ACCENT};
  border-radius: 16px;
  color: ${FG_TEXT};
  padding: 12px;
}
.notification {
  background: ${BG_BASE};
  border: 1.5px solid ${ACCENT2};
  border-radius: 12px;
  color: ${FG_TEXT};
}
.widget-title > button {
  background: ${ACCENT};
  color: ${BG_CRUST};
  border-radius: 8px;
  padding: 4px 10px;
}
SWAYEOF

cat << KITTYEOF > "${CONFIG_DIR}/kitty/kitty.conf"
font_family      JetBrainsMono Nerd Font
bold_font        auto
italic_font      auto
font_size        12.5
window_padding_width 16
cursor_shape beam
enable_audio_bell no
confirm_os_window_close 0
tab_bar_edge top
tab_bar_style powerline
tab_powerline_style slanted

foreground              ${FG_TEXT}
background              ${BG_BASE}
selection_foreground    ${BG_CRUST}
selection_background    ${ACCENT}
cursor                  ${ACCENT}
active_tab_foreground   ${BG_CRUST}
active_tab_background   ${ACCENT}
inactive_tab_foreground ${FG_TEXT}
inactive_tab_background ${BG_MANTLE}

color0  ${SURFACE}
color8  ${FG_SUB}
color1  ${ERR}
color9  ${ERR}
color2  ${OK}
color10 ${OK}
color3  ${WARN}
color11 ${WARN}
color4  ${ACCENT2}
color12 ${ACCENT2}
color5  ${ACCENT}
color13 ${ACCENT}
color6  ${ACCENT3}
color14 ${ACCENT3}
color7  ${FG_TEXT}
color15 ${FG_TEXT}
KITTYEOF

cat << ROFIEOF > "${CONFIG_DIR}/rofi/config.rasi"
configuration {
    modi: "drun,run,window";
    show-icons: true;
    icon-theme: "Papirus-Dark";
    display-drun: "  Apps";
    display-run: "  Run";
    display-window: "  Windows";
    drun-display-format: "{name}";
    font: "JetBrainsMono Nerd Font Bold 12";
}
* {
    bg: ${BG_MANTLE};
    bg-alt: ${BG_BASE};
    fg: ${FG_TEXT};
    accent: ${ACCENT};
    blue: ${ACCENT2};
    crust: ${BG_CRUST};
    background-color: transparent;
    text-color: @fg;
}
window {
    width: 640px;
    background-color: @bg;
    border: 2px solid;
    border-color: @accent;
    border-radius: 16px;
    padding: 18px;
}
mainbox { spacing: 12px; }
inputbar {
    background-color: @bg-alt;
    border: 1.5px solid;
    border-color: @blue;
    border-radius: 12px;
    padding: 10px 14px;
    spacing: 10px;
    children: [prompt, entry];
}
prompt { text-color: @accent; }
entry { placeholder: "Search..."; placeholder-color: #6c7086; }
listview { lines: 8; columns: 1; fixed-height: true; spacing: 6px; }
element { padding: 9px 12px; border-radius: 10px; spacing: 12px; }
element selected { background-color: @accent; text-color: @crust; }
element-icon { size: 24px; }
element-text { text-color: inherit; vertical-align: 0.5; }
ROFIEOF

starship preset "${STARSHIP_PRESET}" -o "${CONFIG_DIR}/starship.toml" 2>/dev/null || true
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    hyprctl reload >/dev/null 2>&1 || true
    hyprctl setcursor Adwaita 24 >/dev/null 2>&1 || true
    pkill -x swaybg 2>/dev/null || true
    if [ -f "${CONFIG_DIR}/wallpapers/${WALLPAPER}" ]; then
        W=$(find "${CONFIG_DIR}/wallpapers" -maxdepth 1 -type f ! -name "catppuccin.png" ! -name "rosepine.png" ! -name "tokyonight.png" ! -name "cyberpunk.png" ! -name "nord.png" ! -name "gruvbox.png" | sort | head -n 1); [ "${THEME_KEY}" = "catppuccin" ] && [ -n "$W" ] || W="${CONFIG_DIR}/wallpapers/${WALLPAPER}"; setsid -f swaybg -i "$W" -m fill >/dev/null 2>&1
    else
        swaybg -c "${BG_BASE}" >/dev/null 2>&1 &
    fi
    pkill -x waybar 2>/dev/null || true
    sleep 0.1
    waybar -c "${CONFIG_DIR}/waybar/config.jsonc" -s "${CONFIG_DIR}/waybar/style.css" >/dev/null 2>&1 &
    waybar -c "${CONFIG_DIR}/waybar/dock.jsonc" -s "${CONFIG_DIR}/waybar/dock.css" >/dev/null 2>&1 &
    pkill -USR1 kitty 2>/dev/null || true
    notify-send -a "Arch Rice" "Template Applied" "${THEME_TITLE}" 2>/dev/null || true
fi
