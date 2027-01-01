#!/bin/bash
export RELPATH=$(dirname $0)/../..;
export LC_ALL=en_US.UTF-8 # ${label%?} must drop a whole character, not a byte of 「メ」
source $RELPATH/lib/icon_map.sh
source $RELPATH/lib/log_handler.sh

CACHE="${TMPDIR}sketchybar/front_app"

# Left edge of the physical notch: 663pt on this 1512pt-wide panel. Measured,
# not NOTCH_WIDTH (200), which is deliberately padded for the q/e items.
# ponytail: 186pt notch assumes default scaling; read NSScreen.auxiliaryTopLeftArea if that changes.
# Cached: the panel doesn't change, and `--query displays` can come back empty
# (seen after `sketchybar --reload`, v2.24.1). Uncached, that made NOTCH_LEFT
# negative, trimmed the label down to "…" and hid the chip.
NOTCH_CACHE="${TMPDIR}sketchybar/notch_left"
NOTCH_LEFT=$(cat "$NOTCH_CACHE" 2>/dev/null)
if [[ -z $NOTCH_LEFT ]]; then
	W=$(sketchybar --query displays | jq '.[0].frame.w // empty | floor')
	[[ -n $W ]] && NOTCH_LEFT=$(( (W - 186) / 2 )) && echo "$NOTCH_LEFT" >"$NOTCH_CACHE"
fi

# ${r:-0}: --query can come back empty mid-reload; without it (( > NOTCH_LEFT )) is a syntax error.
# Positions are global, so a chip on a display right of the notched one is never "over the notch".
right_edge() { local r; r=$(sketchybar --query $NAME 2>/dev/null | jq --argjson w "$((NOTCH_LEFT * 2 + 186))" '[.bounding_rects[]? | select(.origin[0] < $w) | .origin[0] + .size[0]] | max // 0 | floor' 2>/dev/null); echo "${r:-0}"; }

### Set Name and icon of frontapp to currently used app

if [[ -n "$INFO" ]]; then
	echo "$INFO" >"$CACHE"
	sketchybar --set $NAME icon=$(__icon_map "$INFO"; echo $icon_result)
fi
FULL=$(cat "$CACHE" 2>/dev/null)
[[ -z "$FULL" ]] && { sendErr "Can't fetch \$INFO for frontapp" "debug"; exit 0; }

### Trim the label with … until the chip ends left of the notch, so nothing
### disappears behind it. Re-run on space changes too (spaces push it right).

label=$FULL
sketchybar --set $NAME drawing=on label="$label"
[[ -n $NOTCH_LEFT ]] || exit 0 # notch unknown: show it untrimmed rather than eat it
while (( $(right_edge) > NOTCH_LEFT )) && [[ -n $label ]]; do
	label=${label%?}
	sketchybar --set $NAME label="${label}…"
done
# Spaces alone reach the notch: hide the chip outright.
if (( $(right_edge) > NOTCH_LEFT )); then sketchybar --set $NAME drawing=off; fi
