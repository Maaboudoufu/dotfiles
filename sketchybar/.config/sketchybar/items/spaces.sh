#!/bin/bash

## Item properties
dummy_space=(
	icon.padding_left=6
	icon.padding_right=7
	icon.color=$SUBTLE
	padding_left=3
	padding_right=3
	background.color=0x1CFFFFFF # focused-space chip: neutral, a step above the app-icon chips
	background.height=$(($BAR_HEIGHT - 12))
	background.corner_radius=$(($ZONE_CORNER_RADIUS - 2))
	background.drawing=off
	icon.highlight_color=$TEXT
	label.padding_right=20
	label.font="sketchybar-app-font:Regular:16.0"
	label.background.height=$(($BAR_HEIGHT - 12))
	label.background.drawing=off
	label.background.color=$HIGH_HIGH
	label.background.corner_radius=$(($ZONE_CORNER_RADIUS - 2))
	label.y_offset=-1
	label.drawing=on
	label.width=0
	updates=on
)

separator=(
	icon=􀆊
	label.drawing=off
	icon.font="$FONT:Semibold:14.0"
	associated_display=active
	icon.color=$SUBTLE
)

## Space addition
addAerospaceSpaces() {
	# Add the aerospace worksapce change event
	sketchybar --add event aerospace_workspace_change

	sendLog "Detected aerospace spaces : ${SPACES[*]}" "vomit"

	for sid in "${SPACES[@]}"; do # For each existing space add corresponding item
		space=("${dummy_space[@]}")
		space+=(
			icon="$sid"
			script="$SCRIPT_SPACES $sid $HIDE_EMPTY_SPACES"
			drawing=on
		)

		sketchybar --add item space.$sid left \
			--set space.$sid "${space[@]}" \
			--subscribe space.$sid aerospace_workspace_change mouse.clicked mouse.entered

		sendLog "Add aerospace space item id : $sid" "vomit"
	done

	separator+=(
		click_script="echo 'Aerospace does not support creating new workspaces via sketchybar'"
	)

	sketchybar --add item separator left \
		--set separator "${separator[@]}"
}

## Trigger right setup depending on $WINDOW_MANAGER.

# Note:
#	When adding a new WM support, make a new case and a new helper to add spaces, copy space_dummy
#	And apply the necessary changes; then add all the spaces

case "$WINDOW_MANAGER" in
"aerospace")
	SCRIPT_SPACES="export PATH=$PATH; $RELPATH/plugins/spaces/aerospace/script-space.sh"
	SCRIPT_SPACE_WINDOWS="export PATH=$PATH; $RELPATH/plugins/spaces/aerospace/script-windows.sh"

	# AeroSpace's CLI may be installed before its server is ready during login.
	# Retry briefly so a transient startup race does not leave the bar with no
	# workspace items until the next manual reload.
	SPACES=()
	for _ in {1..25}; do
		SPACES=($(aerospace list-workspaces --all 2>/dev/null))
		[ ${#SPACES[@]} -gt 0 ] && break
		sleep 0.2
	done

	if [ ${#SPACES[@]} -eq 0 ]; then
		sendErr "AeroSpace returned no workspaces; workspace items were not added." "info"
	fi

	# Trigger helper to add necessary spaces
	addAerospaceSpaces
	;;
*)
	sendErr "An incorrect Window Manager has been set ($WINDOW_MANAGER), can't add spaces." "info"
	;;
esac

## Add all spaces in a bracket
sketchybar --add bracket spaces '/space\..*/' \
	--set spaces "${zones[@]}"
