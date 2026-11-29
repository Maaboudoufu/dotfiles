#!/bin/bash
# Replaces the sketchybar `aerospace_workspace_change` broadcast (which
# re-runs script-space.sh for every workspace widget -- ~0.4-0.5s each,
# x11 widgets -- on every single focus change) with a direct refresh of
# just the workspace that gained focus and the one that lost it. Those are
# the only two whose icon/highlight state can actually have changed.
set -euo pipefail

CACHE=/tmp/aerospace-last-workspace
STATE=/tmp/aerospace-last-state
WINDOWS_SCRIPT="$HOME/.config/sketchybar/plugins/spaces/aerospace/script-windows.sh"
MUSIC_POSITION_SCRIPT="$HOME/.config/sketchybar/plugins/music/script-position.sh"
HIDE_EMPTY_SPACES=true # matches ~/.config/sketchybar/config.sh

focused=$(aerospace list-workspaces --focused 2>/dev/null)
[ -n "$focused" ] || exit 0

# Highlight first, in one call that sets EVERY space from this fresh focus
# read. Fast switching runs several of these hooks at once; updating only
# focused+prev let a slow one finish last and leave a stale highlight. This way
# whichever hook paints last paints the truth, ~25ms after the switch.
highlight() { # $1 = focused workspace
    local hl=() ws sel
    for ws in $(aerospace list-workspaces --all 2>/dev/null); do
        sel=false; [ "$ws" = "$1" ] && sel=true
        hl+=(--set "space.$ws" icon.highlight=$sel background.drawing=$sel)
    done
    sketchybar --animate tanh 6 "${hl[@]}" 2>/dev/null || true
}
highlight "$focused"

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

# Icons only: script-space.sh would also re-apply the highlight from the
# focus read at the top of this hook, which is stale by the time a slow
# instance gets here and left an old workspace lit.
refresh() {
    NAME="space.$1" bash "$WINDOWS_SCRIPT" "$1" "$HIDE_EMPTY_SPACES"
}

# In parallel so the old highlight clears at the same time the new one appears.
refresh "$focused" &
if [ -n "$prev" ] && [ "$prev" != "$focused" ]; then
    refresh "$prev" &
fi
wait

# The space list may have grown or shrunk: re-trim front_app so it stops left
# of the notch (plugins/frontapp/script.sh).
NAME=front_app bash "$HOME/.config/sketchybar/plugins/frontapp/script.sh"

# music_position_watcher only reacts to the aerospace_workspace_change broadcast
# this hook replaced, so re-check music's side here -- after front_app's re-trim,
# since it measures front_app. Args: INFO_WIDTH ARTWORK_HEIGHT NOTCH_WIDTH
# (must match sketchybar's config.sh / items/music.sh).
bash "$MUSIC_POSITION_SCRIPT" 100 24 200 & # has a 0.3s settle delay; don't hold the hook for it

# Repaint the highlight from a fresh read: overlapping hooks may have painted
# out of order while this one was busy.
highlight "$(aerospace list-workspaces --focused 2>/dev/null)"

# Last, so a run that dies midway (set -e) is retried on the next focus change.
echo "$state" >"$STATE"
