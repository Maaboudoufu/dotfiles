#!/bin/zsh

##
# Renders the date and clock.
#
# Long-running: started once per bar (re)load (update_freq=0) and ticks itself
# on each second boundary. This used to be update_freq=1, i.e. the sketchybar
# server forking this script every second -- and a fork from the server locks
# every malloc zone, which gets slower as its heap grows: ~100ms of CPU per tick
# (~12% of a core, ~5W on battery) after 23 days of uptime. Now the only
# per-second spawn is the small `sketchybar --set` client; zsh builtins
# replace `date`.
##

zmodload zsh/datetime zsh/zselect

# A reload starts a fresh instance; retire the previous one.
for pid in $(pgrep -f 'plugins/calendar/script.sh'); do
	(( pid != $$ && pid != PPID )) && kill $pid 2>/dev/null
done

export LC_TIME=ja_JP.UTF-8
while :; do
	now=$EPOCHSECONDS # one instant for both, so they never straddle midnight
	strftime -s day '%-m月%-d日(%a)' $now
	strftime -s clock '%H:%M:%S' $now
	icon=()
	[[ $day != $last_day ]] && icon=(icon="$day") last_day=$day
	# Server gone (quit, not reloaded): don't linger as an orphan.
	sketchybar --set "${NAME:?}" $icon label="$clock" || exit
	# Sleep to the next second boundary so ticks don't drift and skip a second.
	zselect -t $(( 100 - ${${EPOCHREALTIME#*.}[1,2]} ))
done
