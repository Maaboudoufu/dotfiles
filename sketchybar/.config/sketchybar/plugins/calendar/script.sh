#!/bin/zsh

##
# Renders the date and clock.
#
# Long-running: ticks itself on each second boundary. sketchybar starts a fresh
# one every minute (update_freq=60), so a loop that died does not freeze the
# clock, and one orphaned by quitting sketchybar ends by itself. This used to be update_freq=1, i.e. the sketchybar
# server forking this script every second -- and a fork from the server locks
# every malloc zone, which gets slower as its heap grows: ~100ms of CPU per tick
# (~12% of a core, ~5W on battery) after 23 days of uptime. Now the only
# per-second spawn is the small `sketchybar --set` client; zsh builtins
# replace `date`.
##

zmodload zsh/datetime zsh/zselect

# Retire the previous instance. Anchored, so an editor with this file open survives.
for pid in $(pgrep -f '^/bin/zsh [^ ]*/plugins/calendar/script\.sh$'); do
	(( pid != $$ && pid != PPID )) && kill $pid 2>/dev/null
done

trap exit TERM # quietly, or every replacement logs "Terminated"
export LC_TIME=ja_JP.UTF-8
while :; do
	now=$EPOCHSECONDS # one instant for both, so they never straddle midnight
	strftime -s day '%-m月%-d日(%a)' $now
	strftime -s clock '%H:%M:%S' $now
	icon=()
	[[ $day != $last_day ]] && icon=(icon="$day") last_day=$day
	sketchybar --set "${NAME:?}" $icon label="$clock"
	# Not replaced in time: sketchybar quit. --set succeeds even without a server.
	(( SECONDS > 90 )) && exit
	# Sleep to the next second boundary so ticks don't drift and skip a second.
	zselect -t $(( 100 - ${${EPOCHREALTIME#*.}[1,2]} ))
done
