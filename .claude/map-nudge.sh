#!/bin/bash
# Claude Code hook: before the first code search of a session (and again after a compact),
# point to the per-app Graphify maps. Silent if Graphify or the maps aren't there.
in=$(cat)
cd "${CLAUDE_PROJECT_DIR:-.}" 2>/dev/null || exit 0
command -v graphify >/dev/null 2>&1 && command -v jq >/dev/null 2>&1 || exit 0
seen="${TMPDIR:-/tmp}/map-nudge-$(jq -r '.session_id // "none"' <<<"$in" | tr -cd 'A-Za-z0-9_-')"
if [ "$(jq -r '.hook_event_name // ""' <<<"$in")" = SessionStart ]; then rm -f "$seen"; exit 0; fi
[ -e "$seen" ] && exit 0
if [ "$(jq -r '.tool_name // ""' <<<"$in")" = Bash ]; then
  jq -r '.tool_input.command // ""' <<<"$in" | grep -qE '(^|[^[:alnum:]_-])(grep|rg|find)[[:space:]]' || exit 0
fi
apps=$(ls -d */graphify-out/graph.json 2>/dev/null | cut -d/ -f1 | paste -sd' ' -)
[ -n "$apps" ] || exit 0
touch "$seen"
jq -cn --arg m "Code maps exist for: $apps. Look up code from inside the app's folder, e.g. (cd Fathom && graphify def NAME), also callers NAME, outline FILE, query \"question\". Usually fewer tokens than grep." \
  '{hookSpecificOutput:{hookEventName:"PreToolUse",additionalContext:$m}}'
