#!/bin/bash
[ -S "$(cat /tmp/cmux-last-socket-path 2>/dev/null)" ] || exit 0

EVENT=$(cat)
EVENT_TYPE=$(echo "$EVENT" | jq -r '.hook_event_name // "unknown"')
TOOL=$(echo "$EVENT" | jq -r '.tool_name // ""')

case "$EVENT_TYPE" in
    "Stop")
        cmux notify --title "Claude Code" --body "Session complete"
        ;;
    "PostToolUse")
        case "$TOOL" in Task|Agent) cmux notify --title "Claude Code" --body "Agent finished" ;; esac
        ;;
esac
exit 0
