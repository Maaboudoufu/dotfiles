#!/bin/bash
# Replaces the sketchybar `aerospace_workspace_change` broadcast (which
# re-runs script-space.sh for every workspace widget -- ~0.4-0.5s each,
# x11 widgets -- on every single focus change) with a direct refresh of
# just the workspace that gained focus and the one that lost it. Those are
# the only two whose icon/highlight state can actually have changed.
set -euo pipefail

CACHE=/tmp/aerospace-last-workspace
STATE=/tmp/aerospace-last-state
SPACE_SCRIPT="$HOME/.config/sketchybar/plugins/spaces/aerospace/script-space.sh"
MUSIC_POSITION_SCRIPT="$HOME/.config/sketchybar/plugins/music/script-position.sh"
HIDE_EMPTY_SPACES=true # matches ~/.config/sketchybar/config.sh

focused=$(aerospace list-workspaces --focused 2>/dev/null)
[ -n "$focused" ] || exit 0

# Everything below is derived from the focused workspace plus which apps sit on
# which workspace. With AutoRaise, most focus changes are hovering between
# windows of one workspace, which changes neither -- skip the ~20
# aerospace/jq/sketchybar spawns (~0.3s CPU) when the bar can't have changed.
state="$focused
$(aerospace list-windows --all --format '%{workspace}|%{app-name}' 2>/dev/null | sort)"
[ "$state" = "$(cat "$STATE" 2>/dev/null)" ] && exit 0

mkdir -p "$HOME/.local/state/aerospace"
exec >> "$HOME/.local/state/aerospace/sketchybar-refresh.log" 2>&1

# Space scripts reuse this instead of each asking aerospace again.
export FOCUSED_WORKSPACE=$focused

# Gaps follow the focused workspace's window count, which only changes when
# $state does -- so smart-gaps.sh rides behind the early exit above instead of
# being its own on-focus-changed hook. The `wait` below covers it too.
bash "$HOME/.config/aerospace/smart-gaps.sh" &

prev=$(cat "$CACHE" 2>/dev/null || true)
echo "$focused" >"$CACHE"

refresh() {
    NAME="space.$1" bash "$SPACE_SCRIPT" "$1" "$HIDE_EMPTY_SPACES"
}

# In parallel so the old highlight clears at the same time the new one appears.
refresh "$focused" &
if [ -n "$prev" ] && [ "$prev" != "$focused" ]; then
    refresh "$prev" &
fi
wait

# music_position_watcher (sketchy-items/music.sh) also only reacts to the
# aerospace_workspace_change broadcast this hook stopped sending above, so
# without this it never re-checks the visible workspace count against
# MUSIC_SWAP_THRESHOLD after the initial reload -- music stays stuck at "q"
# as the space list grows and collides with front_app. Called directly, same
# as the space refresh above; cheap and idempotent (it no-ops if the side
# hasn't changed), so it's fine on every focus change, not just threshold
# crossings.
bash "$MUSIC_POSITION_SCRIPT" 5 "$HIDE_EMPTY_SPACES"

# The space list may have grown or shrunk: re-trim front_app so it stops left
# of the notch (plugins/frontapp/script.sh).
NAME=front_app bash "$HOME/.config/sketchybar/plugins/frontapp/script.sh"

# Last, so a run that dies midway (set -e) is retried on the next focus change.
echo "$state" >"$STATE"
