#!/bin/bash
export PATH=/opt/homebrew/bin:$PATH
source "$(dirname "$0")/collision.sh"

# Move the music widget from q (left of notch) to e (right of notch) when
# the left-side items (spaces, separator, front_app) would reach into
# music's text at q. Measured from real geometry rather than counting
# workspaces: the old "more than N spaces" heuristic ignored front_app's own
# width, so 5 spaces + a long app name still overlapped the title.
# front_app is left-aligned, so its edge never depends on where music sits —
# no flapping between q and e.
INFO_WIDTH=${1:-80}
ARTWORK_HEIGHT=${2:-24}
NOTCH_WIDTH=${3:-200}

# ponytail: fixed delay so front_app/space items finish their own handlers for
# the same event before we read their geometry; raise if it still races.
sleep 0.3

# Rightmost visible left-side item. front_app alone isn't enough: its script
# hides the chip (origin -9999) once spaces reach the notch, which read as
# "nothing there" and bounced music back onto the spaces, in a loop.
# Only the first display counts: positions are global, so anything on a monitor
# to its right would always look like it reaches the notch.
read -r screen_w app_right < <(
	{ sketchybar --query displays; for i in spaces separator front_app; do sketchybar --query $i; done; } | jq -rs '
		.[0][0] as $d | [($d.frame.w // 0),
		 ([.[1:][] | .bounding_rects["display-\($d["arrangement-id"])"]? // empty
		   | select(.origin[0] >= $d.frame.x) | .origin[0] + .size[0] - $d.frame.x] | max // 0)] | @tsv'
)
# `--query displays` can come back empty mid-reload; leave music where it is.
[ "${screen_w%.*}" -gt 0 ] 2>/dev/null || exit 0
# music's q footprint: artwork (~square, + its 8px padding_right) + text + 8px gap
q_left=$(((${screen_w%.*} - NOTCH_WIDTH) / 2 - ARTWORK_HEIGHT - 8 - INFO_WIDTH - 8))

pos=q
[ "${app_right%.*}" -gt "$q_left" ] && pos=e

current=$(sketchybar --query music | jq -r '.geometry.position')
[ "$current" = "$pos" ] && exit 0

# music.title/subtitle are pulled backward with negative padding_left so they
# sit flush against music's (the artwork icon's) edge instead of at their
# natural bar-order position — q and e grow in opposite directions from the
# notch, so which item needs the pull, and which way text aligns, flips too:
#
# q grows leftward (away from notch) in add order: music (added first) ends
# up closest to the notch; title/subtitle (added after) would naturally land
# further left of it, so both pull back by INFO_WIDTH to instead hug music's
# left edge, text right-aligned so it reads flush up to the icon.
#
# e grows rightward (away from notch) in add order: music already ends up
# closest to the notch with title naturally following right after it —
# no pull needed there. Only subtitle (added after title) needs to pull back
# by INFO_WIDTH, to stack under title instead of sitting beside it, text
# left-aligned so it reads outward from the icon.
if [ "$pos" = "q" ]; then
	title_padding_left=-$INFO_WIDTH
	subtitle_padding_left=-$INFO_WIDTH
	align=right
else
	title_padding_left=0
	subtitle_padding_left=-$INFO_WIDTH
	align=left
fi

# Undo an in-progress hide from plugins/music/collision.sh's consumers
# (volume/more-menu/cpu-graph hide music while it's at e and they want that
# same stretch of bar) — a real q<->e transition mid-hide would otherwise
# leave music invisible forever, since those consumers only know how to undo
# their own hide, not react to a position change underneath them. Only do
# this if a consumer is actually why it's hidden right now: music can
# legitimately be drawing=off with no collision consumer involved at all
# (script-artwork.sh hides it whenever nothing is playing), and forcing it
# back on in that case would reveal an empty widget.
#
# padding_left=0/background.height/label.width/label.font.size are just the
# normal per-position baseline (collision.sh no longer touches any of these,
# so they're never anything other than this baseline already, but resetting
# them here is free and one less thing to reason about). Wipe the shrink
# bookkeeping outright since a position change makes any in-flight hide
# meaningless (collision.sh's own release() call, whenever the still-open
# consumer eventually makes it, is already a no-op once its marker is gone).
force_drawing=()
[ -d "$MUSIC_SHRINK_DIR" ] && [ -n "$(ls -A "$MUSIC_SHRINK_DIR" 2>/dev/null)" ] && force_drawing=(drawing=on)
rm -rf "$MUSIC_SHRINK_DIR" "$MUSIC_SHRINK_MARKER"

sketchybar --animate tanh 20 \
	--set music position=$pos padding_left=0 background.height=$ARTWORK_HEIGHT "${force_drawing[@]}" \
	--set music.title position=$pos padding_left=$title_padding_left label.align=$align label.width=$INFO_WIDTH label.font.size=10.0 "${force_drawing[@]}" \
	--set music.subtitle position=$pos padding_left=$subtitle_padding_left label.align=$align padding_right=0 label.width=$INFO_WIDTH label.font.size=9.0 "${force_drawing[@]}"
