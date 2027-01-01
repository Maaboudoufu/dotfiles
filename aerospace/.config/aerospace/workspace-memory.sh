#!/bin/bash
# Remember which workspace every window is on; put windows back after an
# AeroSpace restart or a reboot. AeroSpace has no native session restore.
#
#   save          snapshot window -> workspace   (on-focus-changed)
#   restore [id]  move window <id>, or every window not yet handled this
#                 AeroSpace session, to its remembered workspace
#                 (on-window-detected / after-startup-command)
#
# Matching, best first:
#   1. same window id + app       (AeroSpace restart: ids survive)
#   2. same app + window title    (reboot: ids are new)
#   3. same app, most recently seen
# 2 and 3 only apply during the first GRACE seconds of an AeroSpace session,
# so a window you open later isn't yanked to wherever that app used to live.
#
# Only windows that restore has handled get saved. That stops the startup
# moment (every window piled on one workspace) from overwriting the snapshot.
# Closed windows keep their entry, so quitting apps at shutdown loses nothing.
set -uo pipefail

A=/opt/homebrew/bin/aerospace
GRACE=180
KEEP_DAYS=30

dir=$HOME/.local/state/aerospace
mkdir -p "$dir"
db=$dir/workspace-memory.tsv   # id  bundle  workspace  epoch  title
# -a: pgrep skips its own ancestors, and AeroSpace is the one running this.
pid=$(pgrep -a -x AeroSpace | head -1)
[ -n "$pid" ] || exit 0
handled=$dir/workspace-memory.handled.$pid
start=$dir/workspace-memory.start.$pid
now=$(date +%s)
touch "$db" "$handled"
[ -s "$start" ] || echo "$now" > "$start"

list() { "$A" list-windows --all --format $'%{window-id}\t%{app-bundle-id}\t%{workspace}\t%{window-title}'; }

save() {
    local tmp
    tmp=$(mktemp "$dir/workspace-memory.XXXXXX") || exit 0
    list | awk -F'\t' -v OFS='\t' -v now="$now" -v cutoff=$((now - KEEP_DAYS * 86400)) '
        FILENAME == ARGV[1] { h[$1] = 1; next }
        FILENAME == "-"     { if (h[$1]) { print $1, $2, $3, now, $4; id[$1] = 1; key[$2 FS $4] = 1 }; next }
        !id[$1] && !key[$2 FS $5] && $4 >= cutoff
    ' "$handled" - "$db" > "$tmp" && mv "$tmp" "$db" || rm -f "$tmp"
}

restore() {
    local target=${1:-} grace=0 wid bundle ws title want
    [ $((now - $(cat "$start"))) -lt "$GRACE" ] && grace=1
    find "$dir" \( -name 'workspace-memory.handled.*' -o -name 'workspace-memory.start.*' \) \
        ! -name "*.$pid" -delete 2>/dev/null
    list | while IFS=$'\t' read -r wid bundle ws title; do
        [ -z "$target" ] || [ "$wid" = "$target" ] || continue
        grep -qx "$wid" "$handled" && continue
        echo "$wid" >> "$handled"
        want=$(awk -F'\t' -v id="$wid" -v b="$bundle" -v t="$title" -v g="$grace" '
            $2 != b { next }
            $1 == id { w1 = $3 }
            g && $5 == t && $4 >= e2 { w2 = $3; e2 = $4 }
            g && $4 >= e3 { w3 = $3; e3 = $4 }
            END { print (w1 != "" ? w1 : w2 != "" ? w2 : w3) }
        ' "$db")
        [ -n "$want" ] && [ "$want" != "$ws" ] &&
            "$A" move-node-to-workspace --window-id "$wid" "$want" 2>/dev/null
    done
    return 0
}

case "${1:-}" in
    save) save ;;
    restore) restore "${2:-}" ;;
    *) echo "usage: $0 save | restore [window-id]" >&2; exit 2 ;;
esac
