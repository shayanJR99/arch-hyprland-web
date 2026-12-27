#!/usr/bin/env bash
WALL_DIR="$HOME/.config/wallpapers"
DEFAULT_WALL="$WALL_DIR/aurora-mocha.png"

if [ ! -f "$DEFAULT_WALL" ]; then
    python3 "$WALL_DIR/generate_wallpaper.py" "$DEFAULT_WALL"
fi

TARGET_WALL=$(find "$WALL_DIR" -maxdepth 1 -type f \( -iname "*.png" -o -iname "*.jpg" -o -iname "*.jpeg" -o -iname "*.webp" \) | head -n 1)

swww-daemon >/dev/null 2>&1 &
sleep 0.5
swww img "$TARGET_WALL" --transition-type grow --transition-pos 0.5,0.5 --transition-fps 60 --transition-duration 1.2
