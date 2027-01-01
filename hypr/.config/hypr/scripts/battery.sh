#!/bin/sh
# Battery progress bar for hyprlock.
# Averages BAT0 + BAT1 if both exist, else uses whichever is present.

read_cap() { [ -r "/sys/class/power_supply/$1/capacity" ] && cat "/sys/class/power_supply/$1/capacity"; }

b0=$(read_cap BAT0)
b1=$(read_cap BAT1)

if [ -n "$b0" ] && [ -n "$b1" ]; then
    p=$(( (b0 + b1) / 2 ))
elif [ -n "$b0" ]; then
    p=$b0
elif [ -n "$b1" ]; then
    p=$b1
else
    exit 0
fi

# Charging when either one is.
s=
for b in BAT0 BAT1; do
    [ "$(cat "/sys/class/power_supply/$b/status" 2>/dev/null)" = "Charging" ] && s=Charging
done

total=20
filled=$(( p * total / 100 ))
[ "$filled" -gt "$total" ] && filled=$total
empty=$(( total - filled ))

bar=""
i=0; while [ "$i" -lt "$filled" ]; do bar="${bar}▰"; i=$((i+1)); done
i=0; while [ "$i" -lt "$empty"  ]; do bar="${bar}▱"; i=$((i+1)); done

if [ "$s" = "Charging" ]; then
    printf '<b> 󱐋 %3d%% %s </b>' "$p" "$bar"
else
    printf '<b> %3d%% %s </b>' "$p" "$bar"
fi
