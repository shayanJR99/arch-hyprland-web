#!/usr/bin/env bash
set -euo pipefail

CONFIG_DIR="${HOME}/.config"
THEME_KEY="${1:-catppuccin}"

if [ "${THEME_KEY}" = "--menu" ]; then
    CHOICE=$(printf "Catppuccin Mocha\nTokyo Night\nCyberpunk Edge" | rofi -dmenu -i -p "  HyDE Theme")
    case "${CHOICE}" in
        "Catppuccin Mocha") THEME_KEY="catppuccin" ;;
        "Tokyo Night")      THEME_KEY="tokyonight" ;;
        "Cyberpunk Edge")   THEME_KEY="cyberpunk" ;;
        *) exit 0 ;;
    esac
fi

PALETTE_FILE="${CONFIG_DIR}/themes/${THEME_KEY}/palette.env"
[ -f "${PALETTE_FILE}" ] || exit 1
source "${PALETTE_FILE}"

# ۱. به‌روزرسانی ماژول رنگ Hyprland Lua
cat << LUAEOF > "${CONFIG_DIR}/hypr/theme.lua"
return {
    name = "${THEME_TITLE}",
    active_border = { ${HYPR_BORDERS} },
    inactive_border = "${HYPR_INACTIVE}",
    wallpaper = "${CONFIG_DIR}/wallpapers/${WALLPAPER}",
}
LUAEOF

# ۲. تولید استایل Waybar به سبک چندبخشی HyDE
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
#custom-launcher, #workspaces, #window, #clock, #custom-theme,
#custom-browser, #custom-files, #custom-terminal, #custom-monitor,
#cpu, #memory, #custom-notif {
  background: ${BG_MANTLE};
  border: 1.5px solid ${SURFACE};
  border-radius: 12px;
  padding: 0 13px;
}
#custom-launcher {
  background: linear-gradient(135deg, ${ACCENT}, ${ACCENT2});
  color: ${BG_CRUST};
  font-size: 16px;
  padding: 0 16px;
  border: none;
}
#workspaces { padding: 4px 6px; }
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
#custom-browser  { color: ${WARN}; font-size: 15px; }
#custom-files    { color: ${ACCENT}; font-size: 15px; }
#custom-terminal { color: ${OK}; font-size: 15px; }
#custom-monitor  { color: ${ACCENT3}; font-size: 15px; }
#cpu             { color: ${ACCENT2}; }
#memory          { color: ${ACCENT}; }
#custom-notif    { color: ${ERR}; font-size: 15px; }
CSSEOF

# ۳. تولید پالت ترمینال Kitty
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

# ۴. تولید تم منوی برنامه‌های Rofi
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
    width: 600px;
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
listview { lines: 7; columns: 1; fixed-height: true; spacing: 6px; }
element { padding: 9px 12px; border-radius: 10px; spacing: 12px; }
element selected { background-color: @accent; text-color: @crust; }
element-icon { size: 24px; }
element-text { text-color: inherit; vertical-align: 0.5; }
ROFIEOF

# ۵. اعمال زنده روی محیط فعال در صورت اجرا بودن Hyprland
starship preset "${STARSHIP_PRESET}" -o "${CONFIG_DIR}/starship.toml" 2>/dev/null || true
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    hyprctl reload >/dev/null 2>&1 || true
    hyprctl setcursor Adwaita 24 >/dev/null 2>&1 || true
    pkill -x swaybg 2>/dev/null || true
    swaybg -i "${CONFIG_DIR}/wallpapers/${WALLPAPER}" -m fill >/dev/null 2>&1 &
    pkill -x waybar 2>/dev/null || true
    waybar >/dev/null 2>&1 &
    pkill -USR1 kitty 2>/dev/null || true
    notify-send -a "HyDE Theme" "Theme Applied" "${THEME_TITLE}" 2>/dev/null || true
fi
