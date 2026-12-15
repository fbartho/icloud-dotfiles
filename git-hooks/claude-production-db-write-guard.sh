#!/bin/sh
# PreToolUse guard: `supe production db query … --write` runs only in a
# session started with EBRAIN_SUPERVISOR=1 or JINX_SUPERVISOR=1. Never echo the command: it carries SQL.
# A heredoc body fed to `cat` or `tee` is file content, not a command, and is not matched.

INPUT=$(cat)

if command -v jq >/dev/null 2>&1; then
	TOOL_NAME=$(printf '%s' "$INPUT" | jq -r '.tool_name // empty')
	COMMAND=$(printf '%s' "$INPUT" | jq -j '.tool_input.command // empty')
else
	TOOL_NAME=$(printf '%s' "$INPUT" | python3 -c 'import json,sys; d=json.load(sys.stdin); print(d.get("tool_name") or "")' 2>/dev/null)
	COMMAND=$(printf '%s' "$INPUT" | python3 -c 'import json,sys; d=json.load(sys.stdin); sys.stdout.write((d.get("tool_input") or {}).get("command") or "")' 2>/dev/null)
fi

[ "$TOOL_NAME" = "Bash" ] || exit 0
[ "${EBRAIN_SUPERVISOR-}" = 1 ] && exit 0
[ "${JINX_SUPERVISOR-}" = 1 ] && exit 0

EXECUTED=$(printf '%s\n' "$COMMAND" | awk '
	skip {
		line = $0
		sub(/^\t+/, "", line)
		if (line == term) skip = 0
		next
	}
	{
		print
		pos = index($0, "<<")
		if (pos == 0) next
		pre = substr($0, 1, pos - 1)
		rest = substr($0, pos + 2)
		sub(/^-/, "", rest)
		sub(/^[ \t]*/, "", rest)
		if (!match(rest, /^["\x27]?[A-Za-z_][A-Za-z0-9_]*["\x27]?/)) next
		t = substr(rest, 1, RLENGTH)
		if (substr(rest, RLENGTH + 1) ~ /\|/) next
		gsub(/["\x27]/, "", t)
		seg = pre
		gsub(/.*(&&|\|\||[;|(])/, "", seg)
		if (seg ~ /^[ \t]*(cat|tee)([ \t]|$)/) {
			term = t
			skip = 1
		}
	}
')

printf '%s' "$EXECUTED" | grep -qE 'supe[[:space:]]+production[[:space:]]+db[[:space:]]+query' || exit 0
printf '%s' "$EXECUTED" | grep -qE -- '--write' || exit 0

printf '%s\n' '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":"Production database writes run only from the supervisor session. Send the exact command and its preview to the supervisor (Lane 0). To write a note that contains the command, use the Write or Edit tool."}}'
exit 0
