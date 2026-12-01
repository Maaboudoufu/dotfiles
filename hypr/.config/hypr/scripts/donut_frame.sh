#!/bin/bash
# Echoes the path of the donut frame to display now (cycles ~10 fps through
# the frames pre-rendered by donut_generate.sh). Used as hyprlock image
# widget reload_cmd.

FRAMES_DIR="$HOME/.cache/hyprlock_donut/frames"
N=$(find "$FRAMES_DIR" -maxdepth 1 -name 'frame_*.png' | wc -l)
[ "$N" -lt 1 ] && exit 1

F=$(( ($(date +%s%N) / 100000000) % N ))
printf "%s/frame_%03d.png\n" "$FRAMES_DIR" "$F"
