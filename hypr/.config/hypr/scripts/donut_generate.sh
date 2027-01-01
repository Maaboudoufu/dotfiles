#!/bin/bash
# One-shot setup: capture donut.c output, split into frames, render each to PNG.
# Re-run this to regenerate frames (e.g. after changing colors or font).

set -e

CACHE_DIR="$HOME/.cache/hyprlock_donut"
FRAMES_DIR="$CACHE_DIR/frames"
NUM_FRAMES=90
FRAME_LINES=23

# Before deleting the old frames: without donut there would be no new ones.
command -v donut >/dev/null || { echo "donut not found in PATH" >&2; exit 1; }

mkdir -p "$FRAMES_DIR"
rm -f "$FRAMES_DIR"/*.png

RAW="$CACHE_DIR/raw.txt"
timeout 4 donut 2>/dev/null \
    | sed 's/\x1b\[[0-9;]*[a-zA-Z]//g' \
    > "$RAW"

TOTAL_LINES=$(wc -l < "$RAW")
TOTAL_FRAMES=$((TOTAL_LINES / FRAME_LINES))
[ "$NUM_FRAMES" -gt "$TOTAL_FRAMES" ] && NUM_FRAMES=$TOTAL_FRAMES

TMP_FRAME="$CACHE_DIR/.frame.txt"
for i in $(seq 0 $((NUM_FRAMES - 1))); do
    START=$((i * FRAME_LINES + 1))
    END=$((START + FRAME_LINES - 1))
    sed -n "${START},${END}p" "$RAW" > "$TMP_FRAME"
    OUT=$(printf "$FRAMES_DIR/frame_%03d.png" "$i")
    magick -background none -fill '#a0e0ff' \
           -font 'Liberation-Mono' \
           -pointsize 14 -interline-spacing -6 \
           label:@"$TMP_FRAME" PNG32:"$OUT"
done
rm -f "$TMP_FRAME"

echo "Generated $NUM_FRAMES frames in $FRAMES_DIR"
