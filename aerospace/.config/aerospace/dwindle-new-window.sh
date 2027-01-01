#!/bin/bash
# Approximate Hyprland's dwindle/BSP insertion in AeroSpace.
#
# AeroSpace inserts a new window beside the focused window in the focused
# container. Starting with the third tiled window, group the new window with
# its previous sibling. With the normalizations in aerospace.toml enabled,
# `join-with` automatically creates an opposite-orientation child container:
#
#   h_tiles [1, 2, 3] -> h_tiles [1, v_tiles [2, 3]]
#
# Repeating the same operation alternates h/v containers into a spiral.
set -euo pipefail

mkdir -p "$HOME/.local/state/aerospace"
exec >> "$HOME/.local/state/aerospace/dwindle-new-window.log" 2>&1

AEROSPACE_BIN=/opt/homebrew/bin/aerospace
window_id=${AEROSPACE_WINDOW_ID:-}

# This helper is intended for on-window-detected, which always supplies an ID.
[ -n "$window_id" ] || exit 0

window_info=$(
    "$AEROSPACE_BIN" list-windows --all \
        --format '%{window-id}|%{workspace}|%{window-parent-container-layout}' |
        awk -F '|' -v target="$window_id" '$1 == target { print $2 "|" $3; exit }'
)
[ -n "$window_info" ] || exit 0

workspace=${window_info%%|*}
parent_layout=${window_info#*|}
# Count tiled windows only: a floating one would trigger join-with on just two tiles.
window_count=$(
    "$AEROSPACE_BIN" list-windows --workspace "$workspace" --format '%{window-parent-container-layout}' |
        grep -cE '_(tiles|accordion)$'
)

# Floating windows and dialogs report a `floating` parent and must not affect
# the tiling tree.
case "$parent_layout" in
    h_tiles | v_tiles) ;;
    *) exit 0 ;;
esac

# A collapsed nested tree can leave a one-window workspace's root orientation
# vertical. Reassert the desired wide-monitor baseline so windows one and two
# are always a side-by-side 50/50 split.
if [ "$window_count" -le 2 ]; then
    "$AEROSPACE_BIN" layout --window-id "$window_id" --root horizontal || exit 0
    exit 0
fi

# Window may have closed between the lookup above and here (TOCTOU); the
# target id is then gone and the command would fail — that's fine, no-op it.
case "$parent_layout" in
    h_tiles)
        "$AEROSPACE_BIN" join-with --window-id "$window_id" left || true
        ;;
    v_tiles)
        "$AEROSPACE_BIN" join-with --window-id "$window_id" up || true
        ;;
esac
