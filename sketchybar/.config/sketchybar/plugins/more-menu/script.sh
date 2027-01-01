#!/bin/bash
export RELPATH=$(dirname $0)/../..
source $RELPATH/lib/log_handler.sh
source $RELPATH/plugins/music/collision.sh
shopt -s expand_aliases
command -v 'ft-haptic' 2>/dev/null 1>&2 || alias ft-haptic="$RELPATH/bin/ft-haptic"

# A fast second click (e.g. a plain click immediately followed by an
# alt-click) can start a second instance of this script while the first is
# still mid-dispatch: STATE below is a one-time snapshot at
# process start, but menu_set() doesn't write $NAME's icon back
# until after several sketchybar round-trips, so the second instance can read
# the pre-flip icon and dispatch into a different branch than the first is
# still running — e.g. closing the menu while its own open is still in flight. Serialize on $NAME so the second instance's snapshot is
# always taken after the first instance has fully finished, not mid-flight.
LOCKDIR="${TMPDIR}sketchybar/more-menu"
mkdir -p "$LOCKDIR"
LOCKFILE="$LOCKDIR/$NAME.lock"
until (set -o noclobber; : >"$LOCKFILE") 2>/dev/null; do sleep 0.05; done
trap 'rm -f "$LOCKFILE"' EXIT

## Default and global settings
menuitems=($1) # What items will be in the moremenu
INNER_PADDINGS=$2
FONT="$3"
NOTCH_WIDTH=${4:-180}
BAR_HEIGHT=${5:-34}

## Define state depending on the icon of the separator (this is a bad practice tho)
ICON_VALUE="$(sketchybar --query $NAME | sed 's/\\n//g; s/\\\$//g; s/\\ //g' | jq -r '.icon.value')"

if [[ $ICON_VALUE = '|' ]]; then
	STATE=on
else
	STATE=off
fi

## Internal functions
menu_set() {
	sendLog "Toggle moremenu to $1" "debug"

	# Music is hidden only if the opened menu really overlaps it (checked
	# after the reveal below); closing always releases (a no-op if not hidden).
	[ $1 = "off" ] && music_release_for_notch more-menu "$BAR_HEIGHT"

	# One sketchybar invocation, not one per item: each iteration used to
	# spawn its own sketchybar process plus an echo|sed pipeline just to
	# turn "__" back into a space in the item name — three process spawns
	# per item, four items, all landing at the daemon staggered by however
	# long each spawn took relative to the others. A single batched --set
	# call is what makes them actually move together instead of a rolling
	# cascade the music shrink then has to race to catch up with.
	local set_args=()
	for item in ${menuitems[@]}; do
		set_args+=(--set "${item//__/ }" drawing=$1)
	done
	# When setting to on, then update menu items
	if [ $1 = "on" ]; then
		# Same call as the items, and not animated: the pill sits left of this
		# separator, so animating its shrink from 􀯶 to | slid the already-drawn
		# pill ~30px sideways after it popped in. One call = final layout in one frame.
		sketchybar "${set_args[@]}" \
			--set $NAME icon="|" icon.font="$FONT:Bold:16.0" icon.y_offset=2 \
			icon.padding_left=0 icon.padding_right=0
		# Separate call: in the same one, the trigger runs while the items still count as hidden.
		sketchybar --trigger more-menu-update
		music_overlaps "${menuitems[@]//__/ }" &&
			music_shrink_for_notch more-menu "$NOTCH_WIDTH" "$BAR_HEIGHT"
	else
		sketchybar --animate tanh 15 "${set_args[@]}"
		separator=(
			icon="􀯶"
			icon.font="$FONT:Semibold:14.0"
			icon.padding_left=$INNER_PADDINGS
			icon.padding_right=$INNER_PADDINGS
		)
		sketchybar --set $NAME icon.y_offset=0 \
			--animate tanh 15 \
			--set $NAME "${separator[@]}"
	fi
}

## Main logic
case "$SENDER" in
"mouse.entered")
	ft-haptic -n 1
	;;
"mouse.clicked")
	if [ "$STATE" = "off" ]; then
		menu_set "on"
	else
		menu_set "off"
	fi
	;;
esac
