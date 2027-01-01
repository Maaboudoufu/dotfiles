#!/bin/bash
[ -S "$(cat /tmp/cmux-last-socket-path 2>/dev/null)" ] || exit 0

EVENT=$(cat)
EVENT_TYPE=$(echo "$EVENT" | jq -r '.hook_event_name // "unknown"')

case "$EVENT_TYPE" in
    "Stop")
        cmux notify --title "Claude Code" --body "Session complete"
        ;;
    "SubagentStop") # not PostToolUse: that fires as soon as a background agent starts
        cmux notify --title "Claude Code" --body "Agent finished"
        ;;
esac
exit 0
