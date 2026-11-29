#!/bin/bash
export RELPATH=$(dirname $0)/../..
source $RELPATH/lib/set_colors.sh
source $RELPATH/lib/log_handler.sh

## Information querying
batt="$(pmset -g batt)"
PERCENTAGE="$(grep -Eo "[0-9]+%" <<<"$batt" | cut -d% -f1)"
ACCONNECTED="$(grep 'AC Power' <<<"$batt")"
NOTCHARGING="$(grep 'not charging' <<<"$batt")"

if [[ -z "$PERCENTAGE" ]]; then
	sendWarn "No battery detected" "debug"
	exit 0
fi

## Private functions
update() {
	# Defaults
	DRAWING=on
	COLOR=$TEXT

	# Icon depends on charge level; color is always $TEXT (one-color bar)
	case ${PERCENTAGE} in
	9[0-9] | 100)
		ICON=􀛨
		;;
	[6-8][0-9])
		ICON=􀺸
		;;
	[3-5][0-9])
		ICON=􀺶
		;;
	[1-2][0-9])
		ICON=􀛩
		;;
	*)
		ICON=􀛪
		;;
	esac

	[[ $ACCONNECTED != "" ]] && ICON=􀢋

	sketchybar --set $NAME icon="$ICON" \
		icon.color=$COLOR \
		label="$PERCENTAGE %" \
		drawing=$DRAWING
		
	sendLog "Updated battery" "vomit"
}

## Main logic
update
