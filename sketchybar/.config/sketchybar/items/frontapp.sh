#!/bin/bash

## Scripts
SCRIPT_FRONT_APP="export PATH=$PATH; $RELPATH/plugins/frontapp/script.sh"
# The plugin, not an inline `yabai -m window --toggle float`: it is the same
# command behind a `command -v yabai` guard, so on an aerospace/rift setup the
# click logs instead of failing silently. The file existed but nothing used it.
SCRIPT_CLICK_FRONT_APP="export PATH=$PATH; $RELPATH/plugins/frontapp/click.sh"

## Item properties
front_app=(
  background.color=$OVERLAY
  background.height=$(($BAR_HEIGHT - 12))
  background.corner_radius=$(($ZONE_CORNER_RADIUS - 2)) # same as space chips
  background.border_width=1
  background.border_color=$BORDER_COLOR
  icon=􀢌
  icon.font="sketchybar-app-font:Regular:15.0"
  icon.color=$SELECT
  # Even ends, tighter middle: default 5/5 on both left a 10pt gap between
  # icon and text but 5pt ends, and the glyph's own side bearing made the
  # left end read wider than the right.
  icon.padding_left=7
  icon.padding_right=3
  label.padding_left=3
  label.padding_right=9
  script="$SCRIPT_FRONT_APP"
  click_script="$SCRIPT_CLICK_FRONT_APP"
  padding_left=5
  label.color=$TEXT
  associated_display=active
  updates=on # the script hides the chip itself, and must still hear app switches then
)

## Item addition
sketchybar --add item front_app left \
  --set front_app "${front_app[@]}" \
  --subscribe front_app system_woke front_app_switched

sendLog "Added front app item" "vomit"
