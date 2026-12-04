#!/usr/bin/env bash
# Runs launchd/libexec/com.fbartho.daily with stubbed claude and gh, and checks that the job never
# invokes claude, stores release notes, and exits nonzero when gh fails.
# Usage: tests/daily-claude-changelog.sh [dotfiles-dir]
set -euo pipefail

repo="${1:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT

# The script puts $HOME/.local/bin first on PATH, so the stubs live there.
bin="$tmp/.local/bin"
mkdir -p "$bin"
printf '#!/bin/sh\necho "$*" >>"%s"\n' "$tmp/claude-calls" >"$bin/claude"
chmod +x "$bin/claude"
echo claude-changelog >"$tmp/commands"

fail() {
	cat "$tmp/out.log" >&2
	echo "FAIL: $1" >&2
	exit 1
}

# Usage: run <gh stub body> <expected exit status>
run() {
	local body="$1" want="$2" rc=0
	printf '#!/bin/sh\n%s\n' "$body" >"$bin/gh"
	chmod +x "$bin/gh"
	rm -rf "$tmp/store" "$tmp/claude-calls"
	env -i HOME="$tmp" DAILY_COMMANDS_FILE="$tmp/commands" CLAUDE_CHANGELOG_STORE="$tmp/store" \
		/bin/bash "$repo/launchd/libexec/com.fbartho.daily" >"$tmp/out.log" 2>&1 || rc=$?
	[ "$rc" = "$want" ] || fail "exit status $rc, expected $want"
	[ ! -e "$tmp/claude-calls" ] || fail "claude was invoked: $(cat "$tmp/claude-calls")"
}

run 'exit 0' 0
[ -f "$tmp/store/last-refresh" ] || fail "changelog step did not run"
run 'echo boom >&2; exit 1' 1
grep -q "claude changelog: gh api release listing failed: boom$" "$tmp/out.log" || fail "gh failure not logged"
echo "ok"
