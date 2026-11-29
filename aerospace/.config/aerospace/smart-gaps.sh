#!/bin/bash
# Hyprland's smart_gaps for AeroSpace: shrink left/right/bottom outer gaps when
# the focused workspace has one window, restore them once a second window
# appears. bottom has its own (larger) clearance than left/right. top is not
# touched here — it's a static per-monitor value set directly in
# aerospace.toml (AeroSpace's native `gaps.outer.top = [{ monitor.x = N }, ...]`
# syntax) so sketchybar clearance can differ per display.
# Run via on-focus-changed in aerospace.toml. Rewrites the outer.* values in
# the live config and reload-config. Same approach as
# https://github.com/pkwsz/aerospace-dynamic-gaps.
#
# Known ceiling: a transient popup/panel counts as a second window, so it can
# briefly restore the gap before settling back. Upgrade path: delete this file
# and its on-focus-changed hook if AeroSpace ever ships this natively.
set -euo pipefail

# on-focus-changed fires on every workspace switch, window open/close, and
# focus change (including ones dwindle-new-window.sh's own layout/join-with
# calls generate) with no debounce. Without this lock, an older invocation
# computed from a stale window count can finish its sed+reload after a newer
# correct one, silently reverting the gap value. First one in wins; the next
# focus-change event re-checks and converges anyway.
LOCK=/tmp/aerospace-smart-gaps.lock
mkdir "$LOCK" 2>/dev/null || exit 0
trap 'rmdir "$LOCK"' EXIT

mkdir -p "$HOME/.local/state/aerospace"
exec >> "$HOME/.local/state/aerospace/smart-gaps.log" 2>&1

CONFIG="$HOME/.config/aerospace/aerospace.toml"
SIDE_FULL=10
SIDE_SINGLE=8 # small side margin even for a single window, instead of full edge-to-edge
BOTTOM_FULL=10
BOTTOM_SINGLE=8 # still shrinks for a single window, just less all the way to the edge

count=$(aerospace list-windows --workspace focused | wc -l | tr -d ' ')
if [ "$count" -le 1 ]; then side=$SIDE_SINGLE; bottom=$BOTTOM_SINGLE; else side=$SIDE_FULL; bottom=$BOTTOM_FULL; fi

current=$(sed -n -E 's/^outer\.left[[:space:]]*=[[:space:]]*([0-9]+).*/\1/p' "$CONFIG")
[ -n "$current" ] || exit 0   # can't parse current value -> don't hammer reload-config on every focus change
[ "$current" = "$side" ] && exit 0

sed -i '' -E "s/^(outer\.(left|right))[[:space:]]*=.*/\1 = $side/;s/^outer\.bottom[[:space:]]*=.*/outer.bottom = $bottom/" "$CONFIG"
aerospace reload-config >/dev/null 2>&1
